"""문서의 상대 링크가 가리키는 파일이 레포 안에 있는지 검사한다."""
import re
import sys
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[2]
LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")


def main():
    errors, count = [], 0
    for file in sorted(ROOT.rglob("*.md")):
        text = re.sub(r"```.*?```|`[^`\n]*`", "", file.read_text(encoding="utf-8"), flags=re.S)
        for link in LINK.findall(text):
            path = unquote(link.split("#")[0])
            if not path or re.match(r"[a-z]+:", path):
                continue
            count += 1
            target = (file.parent / path).resolve()
            if not target.exists() or not target.is_relative_to(ROOT):
                errors.append(f"{file.relative_to(ROOT).as_posix()}: {link} 파일이 없습니다.")
    for error in errors:
        print(f"::error::{error}")
    print(f"링크 {count}개 확인, 오류 {len(errors)}개")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
