#!/usr/bin/env python3
"""Generate Lua validation schemas and LuaLS types from Lua-defined rules."""

import argparse
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from copy import deepcopy

ROOT = Path(__file__).resolve().parents[1]
LUA_DIRECTORY = ROOT / "lua"
VENDOR_DIRECTORY = LUA_DIRECTORY / "vendor"
LUNAJSON_DIRECTORY = VENDOR_DIRECTORY / "lunajson" / "src"
SCHEMA = LUA_DIRECTORY / "loader" / "customization_schema.lua"
RULES = LUA_DIRECTORY / "loader" / "customization_rules.lua"
DEFINITIONS = ROOT / "definitions" / "customization.d.lua"


def lua_environment():
    """Use project modules and the vendored LunaJson before system modules."""
    env = os.environ.copy()
    paths = [
        str(LUNAJSON_DIRECTORY / "?.lua"),
        str(LUNAJSON_DIRECTORY / "?" / "init.lua"),
        str(LUA_DIRECTORY / "?.lua"),
        str(LUA_DIRECTORY / "?" / "init.lua"),
    ]
    env["LUA_PATH"] = ";".join(paths) + ";" + (env.get("LUA_PATH") or ";")

    # Lua 5.x prefers a version-specific LUA_PATH over LUA_PATH, if present.
    for key in list(env):
        if re.fullmatch(r"LUA_PATH_\d+_\d+", key):
            env[key] = ";".join(paths) + ";" + (env[key] or ";")
    return env

LUA_TOKENS = re.compile(
    r"--\[(?P<comment_level>=*)\[.*?\](?P=comment_level)\]"
    r"|--[^\n]*"
    r"|\[(?P<string_level>=*)\[.*?\](?P=string_level)\]"
    r"""|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'"""
    r"|[A-Za-z_][A-Za-z_0-9]*|[^\s]",
    re.DOTALL,
)
IDENTIFIER = re.compile(r"[A-Za-z_][A-Za-z_0-9]*")
READ_REFERENCES = r"""
local root = arg[1]
local LunaJson = require("lunajson")
local customization = dofile(root .. "/lua/loader/customization.lua")
local allRules = dofile(arg[2])
assert(type(allRules) == "table", "Customization rules must return a table")
local rules = allRules.schema
assert(type(rules) == "table", "Customization rules must provide a schema table")

local function read(file, name)
    local value, err = customization.read(root .. "/" .. file, name)
    assert(type(value) == "table", err or file .. ": expected a " .. name .. " table")
    return value
end

local function types(value)
    if type(value) ~= "table" then
        return type(value)
    end
    local result = {}
    local count, highest = 0, 0
    local hasNumeric, hasString = false, false
    for key in pairs(value) do
        if type(key) == "number" and key >= 1 and key % 1 == 0 then
            hasNumeric = true
            count = count + 1
            highest = math.max(highest, key)
        elseif type(key) == "string" then
            hasString = true
        else
            error("reference keys must be strings or positive integer indices")
        end
    end
    if hasNumeric then
        assert(not hasString and count == highest, "reference arrays must be dense")
        for index = 1, count do
            result[index] = types(value[index])
        end
        return { ["$array"] = result }
    end
    for key, item in pairs(value) do
        assert(key ~= "$array", "$array is reserved for schema arrays")
        result[key] = types(item)
    end
    return result
end

io.write(LunaJson.encode({
    rules = rules,
    config = types(read("lua/buildIn/default_config.lua", "Config")),
    theme = types(read("lua/buildIn/themes/theme_nebula.lua", "Theme")),
    en = types(read("lua/buildIn/languages/en.lua", "Locale")),
    de = types(read("lua/buildIn/languages/de.lua", "Locale"))
}))
"""


def locale_keys():
    keys = set()
    for path in sorted(LUA_DIRECTORY.rglob("*.lua")):
        if path == SCHEMA or VENDOR_DIRECTORY in path.parents:
            continue
        source = path.read_text(encoding="utf-8")
        tokens = [
            match
            for match in LUA_TOKENS.finditer(source)
            if not match[0].startswith("--")
        ]
        for index, token in enumerate(tokens):
            if token[0] != "Locale":
                continue
            if index and tokens[index - 1][0] == ":":
                continue
            if index and tokens[index - 1][0] == "." and not (
                index >= 2 and tokens[index - 2][0] == "."
            ):
                continue
            following = [match[0] for match in tokens[index + 1 : index + 4]]
            if (
                len(following) >= 2
                and following[0] == "."
                and IDENTIFIER.fullmatch(following[1])
            ):
                keys.add(following[1])
            elif following[:1] == ["["]:
                if len(following) == 3 and following[2] == "]":
                    key = re.fullmatch(
                        r"""(["'])([A-Za-z_][A-Za-z_0-9]*)\1""", following[1]
                    )
                    if key:
                        keys.add(key[2])
                        continue
                line = source.count("\n", 0, token.start()) + 1
                raise ValueError(
                    f"{path}:{line}: use a literal Locale key so it can be validated"
                )
    if not keys:
        raise ValueError("No Locale fields found in lua/")
    return {key: "string" for key in sorted(keys)}


def read_references(lua_executable):
    if not (LUNAJSON_DIRECTORY / "lunajson.lua").is_file():
        raise ValueError(
            f"LunaJson not found in {LUNAJSON_DIRECTORY}. "
            "Run 'git submodule update --init --recursive' from the project root."
        )

    if not RULES.is_file():
        raise ValueError(f"Schema rules file not found: {RULES}")

    with tempfile.TemporaryDirectory() as directory:
        script = Path(directory) / "read_references.lua"
        script.write_text(READ_REFERENCES, encoding="utf-8")

        result = subprocess.run(
            [lua_executable, str(script), str(ROOT), str(RULES)],
            check=True,
            capture_output=True,
            text=True,
            encoding="utf-8",
            env=lua_environment(),
        )

    return json.loads(result.stdout)


def as_mapping(value, path):
    """Normalize an empty Lua table and reject non-object rule values."""
    if value == []:
        return {}
    if not isinstance(value, dict):
        raise ValueError(f"Expected a schema rules table at {path}")
    return value


def read_schema_rules(references, section):
    rules = as_mapping(references["rules"], "rules")
    theme = as_mapping(rules.get(section, {}), f"rules.{section}")
    supported = {"colorFields", "colorParentPaths", "arrayItemSchemas", "overrides", "optionalPaths"}
    unknown = theme.keys() - supported
    if unknown:
        raise ValueError(f"Unknown {section} rules: {', '.join(sorted(unknown))}")
    result = {
        name: as_mapping(theme.get(name, {}), f"rules.{section}.{name}")
        for name in supported
    }
    for name in ("colorFields", "colorParentPaths", "optionalPaths"):
        if any(not isinstance(value, bool) for value in result[name].values()):
            raise ValueError(f"rules.{section}.{name} must contain boolean values")
    for name in ("arrayItemSchemas", "overrides"):
        for path, value in result[name].items():
            validate_schema_rule(value, f"rules.{section}.{name}.{path}")
    return result


def validate_schema_rule(value, path):
    """Check explicit schema declarations before rendering them as Lua."""
    if isinstance(value, str) and value.removesuffix("?") in {
        "string", "number", "boolean", "color", "table"
    }:
        return
    if isinstance(value, dict):
        for key, field in value.items():
            if not isinstance(key, str) or not key or key == "?":
                raise ValueError(f"Invalid schema key at {path}: {key!r}")
            if key.endswith("?") and key[:-1] in value:
                raise ValueError(f"Duplicate optional and required schema key at {path}.{key}")
            validate_schema_rule(field, f"{path}.{key}")
        return
    raise ValueError(f"Invalid explicit schema at {path}: {value!r}")


def array_item_override(path, rules):
    """Find an exact array rule, or a single-component wildcard rule."""
    exact = ".".join(path)
    if exact in rules:
        return deepcopy(rules[exact])
    matches = []
    for pattern, schema in rules.items():
        parts = pattern.split(".")
        if len(parts) == len(path) and all(
            part == "*" or part == component
            for part, component in zip(parts, path)
        ):
            matches.append((pattern, schema))
    if len(matches) > 1:
        raise ValueError(f"Ambiguous array rules at {exact}: {', '.join(p for p, _ in matches)}")
    return deepcopy(matches[0][1]) if matches else None


def infer_schema(fields, rules, path=()):
    if isinstance(fields, dict):
        if "$array" in fields:
            override = array_item_override(path, rules["arrayItemSchemas"])
            if override is not None:
                return {"$array": override}

            items = [infer_schema(item, rules, path + ("[]",)) for item in fields["$array"]]
            if not items:
                raise ValueError(f"Empty reference array at {'.'.join(path)}")
            if any(item != items[0] for item in items[1:]):
                raise ValueError(f"Array items must have a common schema at {'.'.join(path)}")
            return {"$array": items[0]}

        return {
            key: infer_schema(value, rules, path + (key,))
            for key, value in fields.items()
        }

    # Accept empty arrays from reference encoders for compatibility.
    if fields == []:
        return {}

    if fields == "string" and path and (
        rules["colorFields"].get(path[-1])
        or rules["colorParentPaths"].get(".".join(path[:-1]))
    ):
        return "color"

    if isinstance(fields, str) and fields in {"string", "number", "boolean"}:
        return fields

    raise ValueError(f"Unsupported reference field type at {'.'.join(path)}: {fields}")


def apply_schema_overrides(schema, fields):
    """Apply explicit schema overrides using dotted paths or tuples of keys."""
    for path, field_type in fields.items():
        if isinstance(path, str):
            path = tuple(path.split("."))

        if not path or any(not isinstance(key, str) or not key or key == "?" for key in path):
            raise ValueError(f"Invalid optional schema path: {path!r}")

        current = schema
        for key in path[:-1]:
            # Reuse an existing optional parent instead of creating a duplicate.
            if key.endswith("?"):
                required_key = key[:-1]
                if required_key in current:
                    current.setdefault(key, current.pop(required_key))
            elif key + "?" in current:
                key += "?"

            current = current.setdefault(key, {})
            if not isinstance(current, dict):
                raise ValueError(f"Optional schema path crosses a non-table field: {'.'.join(path)}")

        key = path[-1]
        # Replace an inferred required key when an optional key is declared.
        if key.endswith("?"):
            current.pop(key[:-1], None)
        elif key + "?" in current:
            key += "?"

        # Explicit overrides take precedence over inferred reference types.
        current[key] = deepcopy(field_type)

    return schema


def mark_optional_paths(schema, paths):
    """Mark inferred fields optional without replacing their nested schema."""
    for path, enabled in sorted(paths.items()):
        if not enabled:
            continue
        parts = path.split(".")
        current = schema
        for key in parts[:-1]:
            current = current.get(key, current.get(key + "?"))
            if not isinstance(current, dict):
                raise ValueError(f"Unknown optional schema path: {path}")
        key = parts[-1]
        if key + "?" in current:
            continue
        if key not in current:
            raise ValueError(f"Unknown optional schema path: {path}")
        field = current.pop(key)
        if isinstance(field, dict):
            current[key + "?"] = field
        else:
            current[key] = field if field.endswith("?") else field + "?"
    return schema


def build_schema(reference, rules):
    schema = apply_schema_overrides(infer_schema(reference, rules), rules["overrides"])
    return mark_optional_paths(schema, rules["optionalPaths"])


def lua_table(fields, depth=0):
    indent = "    " * depth
    lines = ["{"]
    for key, value in sorted(fields.items()):
        name = f"[{json.dumps(key, ensure_ascii=False)}]"
        rendered = (
            lua_table(value, depth + 1)
            if isinstance(value, dict)
            else json.dumps(value)
        )
        lines.append(f"{indent}    {name} = {rendered},")
    lines.append(indent + "}")
    return "\n".join(lines)


def schema_fields(schema):
    """Return real field names, schemas and optionality without schema markers."""
    result = {}
    for key, field in sorted(schema.items()):
        name = key.removesuffix("?")
        optional = key.endswith("?") or isinstance(field, str) and field.endswith("?")
        if name in result:
            raise ValueError(f"Duplicate schema field: {name}")
        result[name] = (field, optional)
    return result


def merge_runtime_schema(config, theme, config_may_be_absent=False,
                         theme_may_be_absent=False):
    """Describe Config after ThemeLoader:apply overlays theme fields.

    Shared objects can contain only configuration fields when their theme
    section is removed. Conversely, a theme can create an optional config
    object. Keep these cases conservative rather than declaring missing
    fields mandatory.
    """
    config_fields = schema_fields(config)
    theme_fields = schema_fields(theme)
    fields = {
        name: (field, optional or config_may_be_absent)
        for name, (field, optional) in config_fields.items()
    }
    for name, (style, optional) in theme_fields.items():
        optional = optional or theme_may_be_absent
        if name in config_fields:
            original, original_optional = config_fields[name]
            original_optional = original_optional or config_may_be_absent
            if (isinstance(original, dict) and isinstance(style, dict)
                    and "$array" not in original and "$array" not in style):
                original_fields = schema_fields(original)
                remaining = original_fields.keys() - schema_fields(style).keys()
                style = merge_runtime_schema(original, style, original_optional, optional)
                # A required config-only field keeps the shared table alive
                # even if its entire theme section is explicitly removed.
                if any(not original_fields[key][1] for key in remaining):
                    optional = optional and original_optional
        fields[name] = (style, optional)
    return {name + ("?" if optional else ""): field
            for name, (field, optional) in fields.items()}


def render_luals(schema):
    """Render standalone LuaLS classes; never execute generated metadata."""
    classes = {}
    names = {}

    def class_name(root, path):
        # Preserve readable identifiers and encode unusual field names.
        parts = [part if IDENTIFIER.fullmatch(part) else "Key_" + part.encode("utf-8").hex()
                 for part in path]
        return "_".join([root, *parts])

    def type_name(field, root, path):
        if isinstance(field, str):
            base = field.removesuffix("?")
            if base not in {"string", "number", "boolean", "color", "table"}:
                raise ValueError(f"Unsupported LuaLS type: {field}")
            return "string" if base == "color" else base
        if not isinstance(field, dict):
            raise ValueError(f"Invalid LuaLS schema at {'.'.join(path)}")
        if "$array" in field:
            item = field["$array"]
            item_type = type_name(item, root, path + ("Item",))
            if isinstance(item, str) and item.endswith("?"):
                item_type = f"({item_type}|nil)"
            return item_type + "[]"
        name = class_name(root, path)
        if name in names and names[name] != (root, path):
            raise ValueError(f"Duplicate LuaLS class name: {name}")
        names[name] = (root, path)
        rows = [f"---@class {name}"]
        for key, (child, optional) in schema_fields(field).items():
            child_type = type_name(child, root, path + (key,))
            # Quoted index syntax supports keys that are not Lua identifiers.
            label = key if IDENTIFIER.fullmatch(key) else "[" + json.dumps(key, ensure_ascii=False) + "]"
            rows.append(f"---@field {label}{'?' if optional else ''} {child_type}")
        classes[name] = "\n".join(rows)
        return name

    roots = {
        "AnxietyUserConfig": schema["config"],
        "AnxietyTheme": schema["theme"],
        "AnxietyLocale": schema["language"],
        "AnxietyConfig": merge_runtime_schema(schema["config"], schema["theme"]),
    }
    for root, fields in roots.items():
        type_name(fields, root, ())
    return ("---@meta\n-- Generated by python/generate_customization_schema.py.\n"
            "-- LuaLS only. Do not require this file at runtime.\n\n"
            + "\n\n".join(classes[name] for name in sorted(classes)) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lua", help="Lua 5.3+ executable used at generation time")
    parser.add_argument(
        "--check",
        action="store_true",
        help="Check whether the tracked schema and LuaLS definitions are current",
    )
    args = parser.parse_args()
    executable = args.lua or next(
        (
            path
            for name in ("lua", "lua5.4", "lua5.3", "texlua")
            if (path := shutil.which(name))
        ),
        None,
    )
    if not executable:
        parser.error(
            "Lua 5.3+ is required to evaluate the reference files (or pass --lua)"
        )

    try:
        language = locale_keys()
        references = read_references(executable)
        for locale in ("en", "de"):
            missing = [
                key for key in language if references[locale].get(key) != "string"
            ]
            if missing:
                raise ValueError(
                    f"language/{locale}.lua: missing string fields: {', '.join(missing)}"
                )
        schema = {"language": language}
        for section in ("config", "theme"):
            schema[section] = build_schema(references[section], read_schema_rules(references, section))
        output = (
            "-- Generated by python/generate_customization_schema.py.\nreturn "
            + lua_table(schema)
            + "\n"
        )
        outputs = {SCHEMA: output, DEFINITIONS: render_luals(schema)}
        if args.check:
            outdated = [str(path.relative_to(ROOT)) for path, content in outputs.items()
                        if not path.is_file() or path.read_text(encoding="utf-8") != content]
            if outdated:
                raise ValueError(f"Outdated generated files: {', '.join(outdated)}. Run without --check.")
        else:
            for path, content in outputs.items():
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(content, encoding="utf-8")
    except subprocess.CalledProcessError as error:
        parser.exit(1, f"{error.stderr.strip() or error.stdout.strip() or error}\n")
    except (OSError, ValueError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
