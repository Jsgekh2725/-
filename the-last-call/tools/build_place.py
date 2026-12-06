#!/usr/bin/env python3
"""
Build a Roblox place file (.rbxlx) that opens directly in Roblox Studio with every
script already in its service and folder (the same layout as default.project.json).

Usage:  python3 tools/build_place.py
Output: build/TheLastCall_Phase1.rbxlx

The map itself is not stored in the file: MapBootstrap builds it when you press Play,
or run  require(game.ServerStorage.MapTools.MapBuilder).Build()  in the Command Bar
(edit mode) and save the place to keep it.
"""
import os
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "TheLastCall_Phase1.rbxlx")

# (service, [folders...], instance name, class, source file)
SCRIPTS = [
    ("ReplicatedStorage", ["Configuration"], "MapLayout", "ModuleScript", "src/ReplicatedStorage/Configuration/MapLayout.lua"),
    ("ReplicatedStorage", ["Configuration"], "DevConfig", "ModuleScript", "src/ReplicatedStorage/Configuration/DevConfig.lua"),
    ("ReplicatedStorage", ["SharedModules"], "MapQueries", "ModuleScript", "src/ReplicatedStorage/SharedModules/MapQueries.lua"),
    ("ServerStorage", ["MapTools"], "MapBuilder", "ModuleScript", "src/ServerStorage/MapTools/MapBuilder.lua"),
    ("ServerStorage", ["MapTools"], "MapValidator", "ModuleScript", "src/ServerStorage/MapTools/MapValidator.lua"),
    ("ServerScriptService", [], "MapBootstrap", "Script", "src/ServerScriptService/MapBootstrap.server.lua"),
    ("ServerScriptService", [], "DevCommands", "Script", "src/ServerScriptService/DevCommands.server.lua"),
]
# Empty folders reserved for later phases (the structure from the game design document).
EMPTY_FOLDERS = {
    "ReplicatedStorage": ["Remotes", "DialogueData", "PuzzleData", "CharacterData"],
    "ServerStorage": ["NPCAssets", "MonsterAssets", "MapAssets", "Collectibles"],
}
SERVICE_ORDER = ["Workspace", "ReplicatedStorage", "ServerStorage", "ServerScriptService"]

_ref = 0


def ref():
    global _ref
    _ref += 1
    return f"RBX{_ref:08X}"


def cdata(text):
    # "]]>" cannot appear inside CDATA: split it across two sections.
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


class Node:
    def __init__(self, cls, name, source=None):
        self.cls, self.name, self.source, self.children = cls, name, source, []

    def child(self, cls, name):
        for c in self.children:
            if c.name == name and c.cls == cls:
                return c
        c = Node(cls, name)
        self.children.append(c)
        return c

    def xml(self, indent=1):
        pad = "\t" * indent
        props = [f'{pad}\t\t<string name="Name">{escape(self.name)}</string>']
        if self.source is not None:
            props.append(f'{pad}\t\t<ProtectedString name="Source">{cdata(self.source)}</ProtectedString>')
        if self.cls == "Script":
            props.append(f'{pad}\t\t<bool name="Disabled">false</bool>')
        out = [f'{pad}<Item class="{self.cls}" referent="{ref()}">', f"{pad}\t<Properties>", *props, f"{pad}\t</Properties>"]
        for c in self.children:
            out.append(c.xml(indent + 1))
        out.append(f"{pad}</Item>")
        return "\n".join(out)


def build():
    services = {s: Node(s, s) for s in SERVICE_ORDER}
    for service, folders in EMPTY_FOLDERS.items():
        for f in folders:
            services[service].child("Folder", f)
    for service, folders, name, cls, path in SCRIPTS:
        node = services[service]
        for f in folders:
            node = node.child("Folder", f)
        with open(os.path.join(ROOT, path), encoding="utf-8") as fh:
            src = fh.read()
        script = Node(cls, name, src)
        node.children.append(script)
    body = "\n".join(services[s].xml() for s in SERVICE_ORDER)
    doc = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
           'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
           'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
           "\t<External>null</External>\n\t<External>nil</External>\n"
           f"{body}\n</roblox>\n")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as fh:
        fh.write(doc)
    return doc


def verify():
    """Parse the file back and check every script round-trips byte for byte."""
    tree = ET.parse(OUT)
    found = {}

    def walk(item, path):
        name = item.find("Properties/string[@name='Name']").text
        here = path + [name]
        src = item.find("Properties/ProtectedString[@name='Source']")
        if src is not None:
            found["/".join(here)] = (item.get("class"), src.text)
        for c in item.findall("Item"):
            walk(c, here)

    for item in tree.getroot().findall("Item"):
        walk(item, [])
    for service, folders, name, cls, path in SCRIPTS:
        key = "/".join([service, *folders, name])
        assert key in found, f"missing {key}"
        got_cls, got_src = found[key]
        with open(os.path.join(ROOT, path), encoding="utf-8") as fh:
            expected = fh.read()
        assert got_cls == cls, f"{key}: class {got_cls} != {cls}"
        assert got_src == expected, f"{key}: source differs after round trip"
    return found


if __name__ == "__main__":
    build()
    found = verify()
    print(f"OK: {os.path.relpath(OUT, ROOT)} ({os.path.getsize(OUT) // 1024} KB), {len(found)} scripts verified")
    for k, (cls, _) in sorted(found.items()):
        print(f"  {cls:13s} {k}")
