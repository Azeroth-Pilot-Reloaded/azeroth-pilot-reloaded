"""Pass a verified terrain ZIP to the tagged release's configured upload targets."""

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

from terrain import CONFIG, LAYOUT_FILE, check_size, verify_archive


TOKENS = {"curseforge": "CF_API_KEY", "wago": "WAGO_API_TOKEN", "wowinterface": "WOWI_API_TOKEN"}


def publish(addon, directory, packager, dry_run):
    build = json.loads((CONFIG / LAYOUT_FILE).read_bytes())["build"]
    projects = json.loads((CONFIG / "projects.json").read_bytes())[addon]
    archive = (directory / f"{addon}-{build}.zip").resolve()
    check_size(archive)
    if not dry_run:
        if not any(projects.values()):
            raise ValueError(f"No publication project configured for {addon}")
        for platform, token in TOKENS.items():
            if projects[platform] and not os.getenv(token):
                raise ValueError(f"Missing {token} for {addon}")

    toc_name = addon + "_Mainline.toc"
    toc = verify_archive(archive, addon, build, projects)

    # The packager reads the root TOC and Git tag to derive the upload metadata.
    # Only the companion TOC and pkgmeta are relevant to this invocation.
    with tempfile.TemporaryDirectory(dir=".") as temporary:
        work = Path(temporary).resolve().relative_to(Path.cwd())
        meta = work / "pkgmeta.yaml"
        meta.write_text(f"package-as: {addon}\nrequired-dependencies:\n  - azeroth-pilot-reloaded\n",
                        encoding="utf-8")
        command = [shutil.which("bash") or "bash", packager.resolve().as_posix(), "-c", "-e", "-l",
                   "-g", "retail", "-m", meta.as_posix(), "-r", "./" + (work / "release").as_posix()]
        if dry_run:
            command.append("-d")
        with Path(toc_name).open("x", encoding="utf-8") as file:
            file.write(toc)
        try:
            subprocess.run(command, env=dict(os.environ, APR_TERRAIN_ARCHIVE=archive.as_posix()), check=True)
        finally:
            Path(toc_name).unlink()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("addon")
    parser.add_argument("directory", type=Path)
    parser.add_argument("packager", type=Path)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    publish(args.addon, args.directory, args.packager, args.dry_run)
