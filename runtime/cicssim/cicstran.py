#!/usr/bin/env python3
"""cicstran - EXEC CICS translator for wc-cicssim (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

  cicstran.py <in.cbl> <out.cbl>
Like the IBM translator: every EXEC CICS ... END-EXEC becomes plain COBOL
(MOVEs into WCCICS-BLOCK, CALL 'WCCICS' USING WCCICS-BLOCK DFHEIBLK <area>),
the program becomes IS INITIAL (fresh WORKING-STORAGE per task, as in CICS),
COPY WCCICSB is added to WORKING-STORAGE, COPY DFHEIBLK and DFHCOMMAREA to
LINKAGE, and PROCEDURE DIVISION gets USING DFHEIBLK DFHCOMMAREA.

Commands: SEND MAP [MAPSET FROM MAPONLY DATAONLY ERASE ERASEAUP CURSOR FREEKB
ALARM], RECEIVE MAP [MAPSET INTO], SEND TEXT FROM [LENGTH ERASE], RETURN
[TRANSID COMMAREA LENGTH], XCTL PROGRAM [COMMAREA LENGTH], LINK PROGRAM
[COMMAREA LENGTH], ASKTIME [ABSTIME], FORMATTIME ABSTIME [YYYYMMDD TIME],
ASSIGN USERID, WRITEQ TS QUEUE FROM [LENGTH ITEM REWRITE], READQ TS QUEUE
INTO [LENGTH ITEM], DELETEQ TS QUEUE, SYNCPOINT [ROLLBACK], ABEND ABCODE,
HANDLE ABEND / IGNORE CONDITION (accepted, no effect). Every command takes
RESP(x) RESP2(y) NOHANDLE. HANDLE AID / HANDLE CONDITION (label jumps) are
refused - write RESP checks and EIBAID tests instead.
"""
from __future__ import annotations
import re, sys
from pathlib import Path

IND = "           "
OPT_FLAGS = {"ERASE", "ERASEAUP", "MAPONLY", "DATAONLY", "CURSOR", "FREEKB", "ALARM",
             "REWRITE", "ROLLBACK", "NOHANDLE", "MAIN", "AUXILIARY", "NEXT", "LAST"}


class TranslateError(Exception):
    pass


def tokens(body: str) -> list[tuple[str, str | None]]:
    """'SEND MAP('X') ERASE RESP(R)' -> [('SEND',None),('MAP',"'X'"),('ERASE',None),...]"""
    out, i, s = [], 0, body.strip()
    while i < len(s):
        if s[i].isspace():
            i += 1
            continue
        m = re.match(r"[A-Z0-9-]+", s[i:], re.I)
        if not m:
            raise TranslateError(f"cannot parse EXEC CICS near: {s[i:i+30]}")
        word = m.group(0).upper()
        i += len(m.group(0))
        while i < len(s) and s[i] == " " and i + 1 < len(s) and s[i + 1] == "(":
            i += 1
        arg = None
        if i < len(s) and s[i] == "(":
            depth, j, q = 0, i, False
            while j < len(s):
                ch = s[j]
                if ch == "'":
                    q = not q
                elif not q and ch == "(":
                    depth += 1
                elif not q and ch == ")":
                    depth -= 1
                    if depth == 0:
                        break
                j += 1
            arg = s[i + 1:j].strip()
            i = j + 1
        out.append((word, arg))
    return out


def mv(src: str, dst: str) -> list[str]:
    return [f"{IND}MOVE {src}", f"{IND}  TO {dst}"] if len(src) + len(dst) > 46 else [f"{IND}MOVE {src} TO {dst}"]


def call(area: str) -> list[str]:
    # RC 12 = the task abended inside the command: stop this program now
    return [f"{IND}CALL 'WCCICS' USING WCCICS-BLOCK DFHEIBLK", f"{IND}    {area}",
            f"{IND}IF RETURN-CODE = 12", f"{IND}    GOBACK", f"{IND}END-IF"]


def length_of(arg: str | None, area: str) -> list[str]:
    if arg:
        return mv(arg, "WCB-LENGTH")
    return [f"{IND}MOVE LENGTH OF {area} TO WCB-LENGTH"]


def translate_cmd(body: str) -> list[str]:
    tk = tokens(body)
    words = [w for w, _ in tk]
    opt = {w: a for w, a in tk}
    flags = " ".join(w for w, a in tk if w in OPT_FLAGS and a is None)
    pre = [f"{IND}INITIALIZE WCCICS-BLOCK"]
    if "RESP" not in opt and "NOHANDLE" not in opt:
        pre.append(f"{IND}MOVE -1 TO WCB-RESP2")   # no RESP: error -> abend
    post: list[str] = []
    if "RESP" in opt:
        post += mv("WCB-RESP", opt["RESP"])
    if "RESP2" in opt:
        post += mv("WCB-RESP2", opt["RESP2"])
    head = words[0]
    second = words[1] if len(words) > 1 else ""

    def fn(name):
        return [f"{IND}MOVE '{name}' TO WCB-FUNC"] + ([f"{IND}MOVE '{flags}' TO WCB-OPTS"] if flags else [])

    if head == "SEND" and second == "MAP":
        mp = opt["MAP"]
        area = opt.get("FROM") or unq(mp) + "O"
        b = fn("SENDMAP") + mv(mp, "WCB-MAP") + mv(opt.get("MAPSET", mp), "WCB-MAPSET")
        return pre + b + call(area if "MAPONLY" not in words else "WCCICS-NULL") + post
    if head == "RECEIVE" and second == "MAP":
        mp = opt["MAP"]
        area = opt.get("INTO") or unq(mp) + "I"
        b = fn("RECVMAP") + mv(mp, "WCB-MAP") + mv(opt.get("MAPSET", mp), "WCB-MAPSET")
        return pre + b + call(area) + post
    if head == "SEND" and second == "TEXT":
        area = opt["FROM"]
        return pre + fn("SENDTEXT") + length_of(opt.get("LENGTH"), area) + call(area) + post
    if head == "RETURN":
        b = fn("RETURN")
        area = "WCCICS-NULL"
        if "TRANSID" in opt:
            b += mv(opt["TRANSID"], "WCB-TRANSID")
        if "COMMAREA" in opt:
            area = opt["COMMAREA"]
            b += length_of(opt.get("LENGTH"), area)
        return pre + b + call(area) + post + [f"{IND}GOBACK"]
    if head == "XCTL":
        b = fn("XCTL") + mv(opt["PROGRAM"], "WCB-PROGRAM")
        area = "WCCICS-NULL"
        if "COMMAREA" in opt:
            area = opt["COMMAREA"]
            b += length_of(opt.get("LENGTH"), area)
        return pre + b + call(area) + post + [f"{IND}IF WCB-RESP = 0", f"{IND}    GOBACK", f"{IND}END-IF"]
    if head == "LINK":
        area = opt.get("COMMAREA", "WCCICS-NULL")
        b = fn("LINK") + mv(opt["PROGRAM"], "WCB-PROGRAM")
        b += length_of(opt.get("LENGTH"), area) if "COMMAREA" in opt else [f"{IND}MOVE 0 TO WCB-LENGTH"]
        b += call(area)
        b += [f"{IND}IF WCB-RESP = 0",
              f"{IND}    MOVE EIBCALEN TO WCCICS-SAVE-CALEN",
              f"{IND}    MOVE WCB-LENGTH TO EIBCALEN",
              f"{IND}    CALL WCB-PROGRAM USING DFHEIBLK {area}",
              f"{IND}    MOVE WCCICS-SAVE-CALEN TO EIBCALEN",
              f"{IND}    MOVE 'LINKRET' TO WCB-FUNC",
              f"{IND}    CALL 'WCCICS' USING WCCICS-BLOCK DFHEIBLK",
              f"{IND}        WCCICS-NULL",
              f"{IND}    IF RETURN-CODE = 12",
              f"{IND}        GOBACK",
              f"{IND}    END-IF",
              f"{IND}END-IF"]
        return pre + b + post
    if head == "ASKTIME":
        return pre + fn("ASKTIME") + call(opt.get("ABSTIME", "WCCICS-NULL")) + post
    if head == "FORMATTIME":
        b = fn("FMTTIME") + call(opt["ABSTIME"])
        if "YYYYMMDD" in opt:
            b += mv("WCB-AUX(1:8)", opt["YYYYMMDD"])
        if "TIME" in opt:
            b += mv("WCB-AUX(9:6)", opt["TIME"])
        return pre + b + post
    if head == "ASSIGN":
        if "USERID" not in opt:
            raise TranslateError("ASSIGN supports USERID only")
        return pre + fn("ASSIGN") + call(opt["USERID"]) + post
    if head in ("WRITEQ", "READQ", "DELETEQ"):
        if "TS" not in words and "TD" in words:
            raise TranslateError("transient data queues are not simulated")
        b = fn({"WRITEQ": "WRITEQTS", "READQ": "READQTS", "DELETEQ": "DELETETS"}[head])
        b += mv(opt["QUEUE"], "WCB-QNAME")
        area = opt.get("FROM") or opt.get("INTO") or "WCCICS-NULL"
        if head != "DELETEQ":
            b += length_of(opt.get("LENGTH"), area)
        if "ITEM" in opt and (head == "READQ" or "REWRITE" in words):
            b += mv(opt["ITEM"], "WCB-ITEM")
        b += call(area)
        if "ITEM" in opt and head == "WRITEQ" and "REWRITE" not in words:
            b += mv("WCB-ITEM", opt["ITEM"])
        return pre + b + post
    if head == "SYNCPOINT":
        return pre + fn("SYNCPT") + call("WCCICS-NULL") + post
    if head == "ABEND":
        return pre + fn("ABEND") + mv(opt.get("ABCODE", "'WCAB'"), "WCB-AUX(1:4)") + call("WCCICS-NULL") + [f"{IND}GOBACK"]
    if (head == "HANDLE" and second == "ABEND") or (head == "IGNORE" and second == "CONDITION"):
        return [f"{IND}CONTINUE"]
    raise TranslateError(f"EXEC CICS {head} {second} is not supported by wc-cicssim")


def unq(v: str) -> str:
    return v[1:-1] if v.startswith("'") and v.endswith("'") else v


def translate(src: str) -> str:
    lines = src.splitlines()
    out: list[str] = []
    i = 0
    has_link = any(re.match(r"^ {7}\s*LINKAGE\s+SECTION", ln[:72]) for ln in lines)
    has_ca = any(re.search(r"\b01\s+DFHCOMMAREA\b", ln[7:72]) for ln in lines)
    while i < len(lines):
        ln = lines[i]
        code = ln[7:72] if len(ln) > 7 and ln[6:7] not in ("*", "/") else ""
        m = re.search(r"\bEXEC\s+CICS\b", code)
        if m:
            buf, j = code[m.end():], i
            while "END-EXEC" not in buf:
                j += 1
                if j >= len(lines):
                    raise TranslateError(f"line {i+1}: EXEC CICS without END-EXEC")
                nxt = lines[j]
                buf += " " + (nxt[7:72] if nxt[6:7] not in ("*", "/") else "")
            body, _, after = buf.partition("END-EXEC")
            before = code[:m.start()].strip()
            if before:
                out.append(IND + before)
            try:
                gen = translate_cmd(body)
            except TranslateError as e:
                raise TranslateError(f"line {i+1}: {e}") from None
            out.append(f"      *> {('EXEC CICS ' + ' '.join(body.split()))[:62]}")
            out += gen
            if after.strip():
                out[-1] += " " + after.strip()
            i = j + 1
            continue
        if re.match(r"^\s*PROGRAM-ID\.\s*([A-Z0-9-]+)\s*\.", code, re.I) and "INITIAL" not in code.upper():
            name = re.match(r"^\s*PROGRAM-ID\.\s*([A-Z0-9-]+)", code, re.I).group(1)
            out.append(f"       PROGRAM-ID. {name} IS INITIAL.")
            i += 1
            continue
        if re.match(r"^\s*WORKING-STORAGE\s+SECTION\s*\.", code, re.I):
            out += [ln, "       COPY WCCICSB."]
            i += 1
            continue
        if re.match(r"^\s*LINKAGE\s+SECTION\s*\.", code, re.I):
            out += [ln, "       COPY DFHEIBLK."]
            i += 1
            continue
        if re.match(r"^\s*PROCEDURE\s+DIVISION\s*\.", code, re.I):
            if not has_link:
                out += ["       LINKAGE SECTION.", "       COPY DFHEIBLK."]
            if not has_ca:
                out.append("       01  DFHCOMMAREA                  PIC X(1).")
            out.append("       PROCEDURE DIVISION USING DFHEIBLK DFHCOMMAREA.")
            i += 1
            continue
        if re.match(r"^\s*PROCEDURE\s+DIVISION\s+USING", code, re.I):
            raise TranslateError(f"line {i+1}: a CICS program's PROCEDURE DIVISION takes no USING")
        out.append(ln)
        i += 1
    for n, ln in enumerate(out, 1):
        if len(ln) > 72 and ln[6:7] != "*":
            raise TranslateError(f"generated line {n} beyond column 72: {ln.strip()[:50]}")
    return "\n".join(out) + "\n"


def main(args):
    if len(args) != 2:
        print(__doc__)
        return 2
    try:
        Path(args[1]).write_text(translate(Path(args[0]).read_text()))
    except TranslateError as e:
        print(f"CICSTRAN {Path(args[0]).name}: {e}")
        return 8
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
