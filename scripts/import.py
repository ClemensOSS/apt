"""Copy reviewed Debian build outputs into a suite without replacing published files."""
import argparse
from email.parser import Parser
import hashlib
from pathlib import Path
import re
import shutil
import subprocess


def digest(path):
	with path.open("rb") as stream:
		return hashlib.file_digest(stream, "sha256").hexdigest()


def sourceFiles(directory, source, version):
	control = directory / f"{source}_{version}.dsc"
	fields = Parser().parsestr(control.read_text())
	if fields["Source"] != source or fields["Version"] != version or not fields["Checksums-Sha256"]:
		raise ValueError(f"Missing checksums or wrong source in {control}")
	yield control
	for line in fields["Checksums-Sha256"].strip().splitlines():
		checksum, size, name = line.split()
		path = directory / name
		if path.name != name or not name.startswith(source + "_") or path.is_symlink():
			raise ValueError(f"Unexpected source file {name}")
		if path.stat().st_size != int(size) or digest(path) != checksum:
			raise ValueError(f"Source verification failed for {path}")
		yield path


def importPackages(suite, directory, binaries):
	root = Path("pool") if suite == "trixie" else Path("pool") / suite
	pending = {}
	for binary in binaries:
		fields = subprocess.check_output([
			"dpkg-deb", "--show", "--showformat=${Package} ${Version} ${Architecture} ${Section} ${source:Package} ${source:Version}",
			binary
		], text=True)
		name, version, architecture, section, source, sourceVersion = fields.split()
		if architecture not in ("all", "amd64") or name.endswith("-dbgsym"):
			raise ValueError(f"Unsupported package {binary}")
		component = section.split("/")[0] if "/" in section else "main"
		if component != "main" and (suite != "trixie" or component not in ("contrib", "non-free")):
			raise ValueError(f"Unsupported section {section} for {suite}")
		if not all(re.fullmatch(r"[a-z0-9][a-z0-9+.-]*", item) for item in (source, name)):
			raise ValueError(f"Invalid package name in {binary}")
		prefix = source[:4] if source.startswith("lib") else source[0]
		target = root / component / prefix / source
		files = {target / path.name: path for path in sourceFiles(directory, source, sourceVersion)}
		files[target / f"{name}_{version}_{architecture}.deb"] = binary
		for output, path in files.items():
			existing = pending.get(output, output)
			if path.is_symlink() or (existing.exists() and digest(existing) != digest(path)):
				raise ValueError(f"Refusing symlink or changed content for {output}")
			pending[output] = path

	for output, path in pending.items():
		if not output.exists():
			output.parent.mkdir(parents=True, exist_ok=True)
			with output.open("xb") as destination, path.open("rb") as stream:
				shutil.copyfileobj(stream, destination)
			print(output)


if __name__ == "__main__":
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("suite", choices=["trixie", "sid", "resolute"])
	parser.add_argument("sources", type=Path)
	parser.add_argument("binaries", type=Path, nargs="+")
	args = parser.parse_args()
	importPackages(args.suite, args.sources, args.binaries)
