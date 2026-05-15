#!/usr/bin/env python3
"""
将文件前导的空格按每4个空格替换为一个制表符的工具。
用法示例：
  python scripts/convert_indent.py entry/src/main/cangjie/ui/AppliedDemandsView.cj
  python scripts/convert_indent.py entry/src/main/cangjie/ui -r --ext .cj

特性：
- 支持单文件或目录（可递归）
- 支持备份（.bak）和 dry-run
- 保留不能被整除的剩余空格
- 不改变行尾和非前导空格
"""
from __future__ import annotations
import argparse
import sys
from pathlib import Path
import re
from typing import Iterable


def convert_leading_spaces_to_tabs(text: str, spaces_per_tab: int = 4) -> tuple[str, int]:
    """把每行前导空格按 spaces_per_tab 转为 tab，返回 (new_text, replacements_count)。"""
    out_lines = []
    replacements = 0
    for line in text.splitlines(keepends=True):
        # 找到前导的空白（包括空格和已有的制表符）
        m = re.match(r'^(?P<lead>[ \t]*)', line)
        lead = m.group('lead') if m else ''
        if lead:
            # 对前导片段中的每个连续段进行处理（制表符段保持，空格段按需要替换）
            new_lead_parts = []
            idx = 0
            while idx < len(lead):
                ch = lead[idx]
                if ch == '\t':
                    new_lead_parts.append('\t')
                    idx += 1
                else:
                    # 连续空格段
                    j = idx
                    while j < len(lead) and lead[j] == ' ':
                        j += 1
                    n_spaces = j - idx
                    tabs = n_spaces // spaces_per_tab
                    rem = n_spaces % spaces_per_tab
                    new_lead_parts.append('\t' * tabs + ' ' * rem)
                    if tabs > 0:
                        replacements += tabs
                    idx = j
            new_lead = ''.join(new_lead_parts)
            new_line = new_lead + line[len(lead):]
            out_lines.append(new_line)
        else:
            out_lines.append(line)
    return ''.join(out_lines), replacements


def iter_files(paths: Iterable[Path], recursive: bool, ext_filter: str | None):
    for p in paths:
        s = str(p)
        # 支持 glob 模式（例如 *.cj, src/**/*.cj）
        if any(ch in s for ch in "*?["):
            p_path = Path(s)
            if p_path.is_absolute():
                base = p_path.parent
                pattern = p_path.name
            else:
                base = Path('.')
                pattern = s
            glob_iter = base.rglob(pattern) if recursive else base.glob(pattern)
            for f in glob_iter:
                if f.is_file() and (ext_filter is None or f.suffix == ext_filter):
                    yield f
            continue

        if p.is_file():
            if ext_filter is None or p.suffix == ext_filter:
                yield p
        elif p.is_dir():
            if recursive:
                for f in p.rglob(f'*{ext_filter or ""}'):
                    if f.is_file():
                        if ext_filter is None or f.suffix == ext_filter:
                            yield f
            else:
                for f in p.iterdir():
                    if f.is_file() and (ext_filter is None or f.suffix == ext_filter):
                        yield f
        else:
            continue


def process_file(path: Path, in_place: bool, backup: bool, dry_run: bool, spaces_per_tab: int, encoding: str) -> tuple[int, int]:
    """返回 (replacements, bytes_written_or_0)"""
    text = path.read_text(encoding=encoding)
    new_text, repl = convert_leading_spaces_to_tabs(text, spaces_per_tab=spaces_per_tab)
    if repl == 0:
        return 0, 0
    if dry_run:
        return repl, 0
    if backup:
        bak = path.with_suffix(path.suffix + '.bak')
        bak.write_text(text, encoding=encoding)
    if in_place:
        path.write_text(new_text, encoding=encoding)
        return repl, len(new_text.encode(encoding))
    else:
        # 输出到 stdout（仅在单文件且非 in_place 时有意义）
        sys.stdout.write(new_text)
        return repl, len(new_text.encode(encoding))


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description='Convert leading spaces to tabs (spaces per tab = 4 by default)')
    p.add_argument('paths', nargs='+', help='File or directory paths to process')
    p.add_argument('-r', '--recursive', action='store_true', help='Recurse into directories')
    p.add_argument('--ext', default='.cj', help='File extension filter (e.g. .cj). Use empty string for no filter')
    p.add_argument('--spaces', type=int, default=4, help='Number of spaces equal to one tab')
    p.add_argument('-n', '--dry-run', action='store_true', help='Show what would change without writing files')
    p.add_argument('-b', '--backup', action='store_true', help='Create a .bak backup of each modified file')
    p.add_argument('--encoding', default='utf-8', help='File encoding to read/write (default utf-8)')
    p.add_argument('--in-place', dest='in_place', action='store_true', help='Write changes back to files (default)')
    p.add_argument('--no-in-place', dest='in_place', action='store_false', help="Don't write back; dump to stdout when a single file")
    p.set_defaults(in_place=True)
    args = p.parse_args(argv)

    paths = [Path(x) for x in args.paths]
    ext_filter = args.ext if args.ext != '' else None
    total_repl = 0
    total_bytes = 0
    files_changed = 0

    for f in iter_files(paths, recursive=args.recursive, ext_filter=ext_filter):
        try:
            repl, written = process_file(f, in_place=args.in_place, backup=args.backup, dry_run=args.dry_run, spaces_per_tab=args.spaces, encoding=args.encoding)
        except Exception as e:
            print(f'Error processing {f}: {e}', file=sys.stderr)
            continue
        if repl > 0:
            files_changed += 1
            total_repl += repl
            total_bytes += written
            print(f'Modified: {f}  tabs_added: {repl}')
        else:
            print(f'Unchanged: {f}')

    print(f'Total files changed: {files_changed}, total tabs added: {total_repl}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
