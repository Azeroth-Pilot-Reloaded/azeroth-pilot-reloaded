// Repack complete tile fields into independently decodable 16 KiB zlib blocks.
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const zlib = require("node:zlib");
const assert = require("node:assert/strict");

const alphabet = Buffer.from("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/");
const digit = new Uint8Array(256).fill(255);
alphabet.forEach((value, i) => {
    digit[value] = i;
});

function number(bytes, pos, width) {
    let value = 0;
    for (let i = 0; i < width; i++) {
        const d = digit[bytes[pos + i]];
        assert.ok(d < 64);
        value = value * 64 + d;
    }
    return value;
}

function columns(buffer, offset, stride, count, value) {
    for (let i = 0; i < count; i++) {
        buffer[offset + i * stride] = value % 256;
        value = Math.floor(value / 256);
    }
    assert.equal(value, 0);
}

function floorColumns(bytes, width) {
    const cells = number(bytes, 0, 3);
    let pos = 3;
    let layers = 0;
    for (let i = 0; i < cells; i++) {
        const count = number(bytes, pos + 3, 1);
        layers += count;
        pos += 4 + count * (3 + width);
    }
    const links = number(bytes, pos, 3);
    assert.equal(pos + 3 + links * 5, bytes.length);
    const start = 12 + 4 * cells;
    const tail = start + 5 * layers;
    const data = Buffer.alloc(tail + 5 * links);
    data.writeUInt32LE(cells, 0);
    data.writeUInt32LE(layers, 4);
    data.writeUInt32LE(links, 8);
    const prevHeight = new Uint32Array(64);
    const mod = 64 ** width;
    let previous = 0;
    let row = 0;
    pos = 3;
    for (let i = 0; i < cells; i++) {
        const cell = number(bytes, pos, 3);
        columns(data, 12 + i, cells, 3, (cell - previous + 262144) % 262144);
        previous = cell;
        const count = number(bytes, pos + 3, 1);
        data[12 + 3 * cells + i] = count;
        pos += 4;
        for (let layer = 0; layer < count; layer++, row++) {
            data[start + row] = number(bytes, pos, 1);
            const height = number(bytes, pos + 1, width);
            columns(data, start + layers + row, layers, 3, (height - prevHeight[layer] + mod) % mod);
            prevHeight[layer] = height;
            columns(data, start + 4 * layers + row, layers, 1, number(bytes, pos + 1 + width, 2));
            pos += 3 + width;
        }
    }
    previous = 0;
    pos += 3;
    for (let i = 0; i < links; i++, pos += 5) {
        const node = number(bytes, pos, 3);
        columns(data, tail + i, links, 3, (node - previous + 262144) % 262144);
        previous = node;
        data[tail + 3 * links + i] = number(bytes, pos + 3, 1);
        data[tail + 4 * links + i] = number(bytes, pos + 4, 1);
    }
    return data;
}

function graphColumns(bytes) {
    const nodes = number(bytes, 0, 2);
    const start = 2 + 7 * nodes;
    const edges = (bytes.length - start) / 14;
    assert.ok(Number.isInteger(edges) && edges >= 0);
    const data = Buffer.alloc(bytes.length);
    bytes.copy(data, 0, 0, 2);
    for (const [offset, count, width] of [
        [2, nodes, 7],
        [start, edges, 14],
    ]) {
        for (let row = 0; row < count; row++) {
            for (let col = 0; col < width; col++) {
                const pos = offset + row * width;
                const base = width === 14 && col >= 6 && col < 12 ? digit[bytes[pos + 3 + (col % 3)]] : 0;
                data[offset + col * count + row] = (digit[bytes[pos + col]] - base + 64) % 64;
            }
        }
    }
    return data;
}

// Each collision record is a row of 18-bit integers. Separate the byte planes
// so zlib can exploit the smooth heights and repeated occupancy masks.
function collisionColumns(wire, field, stride) {
    const rows = wire.length / (3 * stride);
    assert.ok(Number.isInteger(rows) && rows > 0);
    const columns = Array.from({ length: stride }, () => Buffer.alloc(rows * 3));
    const previous = new Int32Array(stride);
    for (let row = 0; row < rows; row++) {
        let centre = 0, lastMask = 0;
        for (let col = 0; col < stride; col++) {
            const value = number(wire, (row * stride + col) * 3, 3);
            let residual = value;
            if (field === "support" && col === 2) centre = value;
            if (field === "support" && col > 2) residual -= centre;
            if (field === "subclearance" && col > 1) residual ^= lastMask;
            lastMask = value;
            const current = residual;
            if (col === 0 || (field === "support" && col >= 2)) residual -= previous[col];
            previous[col] = current;
            columns[col][row] = residual & 255;
            columns[col][rows + row] = (residual >>> 8) & 255;
            columns[col][2 * rows + row] = (residual >>> 16) & 3;
        }
    }
    return columns;
}

function encode(field, parts, width) {
    const original = parts.map(s => JSON.stringify(s)).join(",");
    const stride = { support: 7, clearance: 2, subclearance: 17 }[field];
    if (!stride && field !== "floor" && field !== "graph") return original;
    const wire = Buffer.concat(parts.map(s => zlib.inflateSync(Buffer.from(s, "base64"))));
    if (!wire.length) return original;
    const columns = stride ? collisionColumns(wire, field, stride)
        : [field === "floor" ? floorColumns(wire, width) : graphColumns(wire)];
    const chunks = [stride ? '[0]="columns"' : "[0]=true"];
    for (const column of columns) {
        for (let p = 0; p < column.length; p += 16384) {
            const bytes = zlib.deflateSync(column.subarray(p, p + 16384), { level: 7 });
            chunks.push(JSON.stringify(bytes.toString("base64")));
        }
    }
    const encoded = chunks.join(",");
    return encoded.length < original.length ? encoded : original;
}

function encodeWorld(source, dest, world, build) {
    const dir = path.join(source, String(world));
    const manifestBytes = fs.readFileSync(path.join(dir, "PACK.json"));
    const manifest = JSON.parse(manifestBytes);
    const hash = data => crypto.createHash("sha256").update(data).digest("hex");
    const generation = JSON.parse(fs.readFileSync(path.join(dir, "Generation.json")));
    assert.equal(hash(manifestBytes), generation.packManifestSha256);
    assert.equal(manifest.grid.build, build);
    assert.equal(manifest.grid.product, "wow");
    assert.equal(manifest.profile, "retail");
    assert.deepEqual(Object.keys(manifest.maps), [String(world)]);
    const fields = new Map(), files = [];
    for (const name of manifest.loadOrder) {
        assert.ok(new RegExp("^Nav/Nav" + world + "(?:_[0-9]+)?\\.lua$").test(name));
        const bytes = fs.readFileSync(path.join(dir, name));
        assert.equal(hash(bytes), manifest.files[name], name);
        const lines = bytes.toString("utf8").trimEnd().split(/\r?\n/);
        const guard = 'if not terrain:MatchesGeneratedTerrain("retail","' + build + '") then return end';
        assert.equal(lines[1], guard);
        lines[1] = guard.replace("if not", "if terrain.terrainPackVersion ~= 1 or not");
        const output = [];
        for (const line of lines) {
            if (!line.startsWith("D.packed.")) {
                output.push(line);
                continue;
            }
            const match = /^(D\.packed\.(\w+)\[\d+\])(?:\[(\d+)\])?=(.*)$/.exec(line);
            assert.ok(match, "Unknown terrain assignment");
            const [, key, field, index, value] = match;
            if (index) {
                const parts = fields.get(key).parts;
                assert.equal(Number(index), parts.length + 1);
                assert.match(value, /^"[A-Za-z0-9+/=]+"$/);
                parts.push(JSON.parse(value));
            } else {
                assert.ok(!fields.has(key));
                assert.match(value, /^\{(?:"[A-Za-z0-9+/=]+"(?:,"[A-Za-z0-9+/=]+")*)?\}$/);
                const entry = {key, field, parts: JSON.parse("[" + value.slice(1, -1) + "]")};
                fields.set(key, entry);
                output.push(entry);
            }
        }
        files.push([name, output]);
    }
    const width = manifest.maps[world].heightDigits || manifest.heightDigits || 2;
    fs.mkdirSync(path.join(dest, String(world), "Nav"), { recursive: true });
    for (const [name, lines] of files) {
        const encoded = lines.map(line => typeof line === "string" ? line
            : line.key + "={" + encode(line.field, line.parts, width) + "}");
        fs.writeFileSync(path.join(dest, String(world), name), encoded.join("\n") + "\n");
    }
}

if (require.main === module) {
    const [source, dest, build, ...worlds] = process.argv.slice(2);
    for (const world of worlds) encodeWorld(source, dest, world, build);
}

