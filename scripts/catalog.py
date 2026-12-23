"""List the newest available version of each binary package."""
import html
from pathlib import Path
import subprocess
import sys


def latestPackages(suite, pool):
	packages = {}
	for path in sorted(Path(pool).rglob("*.deb")):
		fields = subprocess.check_output([
			"dpkg-deb", "--show",
			"--showformat=${Package}\\t${Version}\\t${Architecture}\\t${binary:Summary}",
			str(path)
		], text=True)
		name, version, architecture, description = fields.split("\t", 3)
		if name in packages:
			previous = packages[name][0]
			comparison = subprocess.run(["dpkg", "--compare-versions", version, "gt", previous])
			if comparison.returncode == 1:
				continue
			comparison.check_returncode()
		packages[name] = version, architecture, description
	return [(suite, name, *packages[name]) for name in sorted(packages)]


def packageTable(rows):
	if not rows:
		return "<p>No packages have been published yet.</p>"
	lines = [
		"<table>",
		"<thead><tr><th>Suite</th><th>Package</th><th>Version</th><th>Arch</th><th>Description</th></tr></thead>",
		"<tbody>"
	]
	for row in rows:
		cells = "".join("<td>" + html.escape(value) + "</td>" for value in row)
		lines.append("<tr>" + cells + "</tr>")
	lines.extend(["</tbody>", "</table>"])
	return "\n".join(lines)


def renderCatalog(path):
	start = "<!-- packages -->"
	end = "<!-- /packages -->"
	page = path.read_text()
	before, rest = page.split(start)
	_, after = rest.split(end)
	path.write_text(before + start + "\n" + packageTable(latestPackages("Trixie", "pool/main") + latestPackages("Sid", "pool/sid/main")) + "\n" + end + after)


if __name__ == "__main__":
	renderCatalog(Path(sys.argv[1]))
