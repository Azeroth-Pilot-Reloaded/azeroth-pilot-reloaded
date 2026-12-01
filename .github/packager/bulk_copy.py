"""Stage ordinary release files and return the paths requiring WoW Packager filters."""

from pathlib import Path
import shutil
import sys


def stage(source, destination, entries, line_ending):
    copied = 0
    for entry in entries:
        plain, name = entry.rstrip("\n").split("\t", 1)
        path = source / name
        # TOCs select clients. Plain-copy can still declare an embedded library.
        if path.suffix == ".toc" or plain:
            yield name
            continue

        data = None
        if path.suffix in {".lua", ".xml", ".txt", ".md"}:
            data = path.read_bytes()
            # Every substitution, conditional block and embedded-library marker
            # contains @. Let the official filters decide what any such file means.
            if b"@" in data or b"\0" in data:
                yield name
                continue
            data = data.replace(b"\r\n", b"\n").removesuffix(b"\r")
            if line_ending == "dos":
                data = data.replace(b"\n", b"\r\n")

        target = destination / name
        target.parent.mkdir(parents=True, exist_ok=True)
        if data is None:
            shutil.copy(path, target)
        else:
            target.write_bytes(data)
        copied += 1
    print(f"Bulk copied {copied} release files", file=sys.stderr)


if __name__ == "__main__":
    for name in stage(Path.cwd(), Path(sys.argv[1]), sys.stdin, sys.argv[2]):
        print(name)
