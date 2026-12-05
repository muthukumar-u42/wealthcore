# Contributing to WealthCore

Thanks for helping build a realistic estate for modernisation practice.

## Ground rules
1. **The SRS governs.** `documentation/srs/` (v2.0 + errata) is the specification.
   If code and SRS disagree, open an issue; if a worked-example number and
   `documentation/srs/tools/golden_calcs.py` disagree, the script wins.
2. **Mainframe is the book of record.** Java never writes a mainframe-owned table;
   it calls a COBOL DB2 stored procedure or sends a queue message (WC-OWN-001, JV-001).
3. **Rule IDs in code.** Put `*> RULE <APP>-BR-nnn` (COBOL) or `// RULE <APP>-BR-nnn`
   (Java) at the paragraph/method implementing a rule. The rule catalog is generated from these.
4. **Money is exact.** COBOL `ROUNDED` at defined rounding points; Java `BigDecimal`
   HALF_UP (CEILING for regulatory fees). `double` is forbidden for money.
5. **Naming.** Programs `AAA`+type+`nnnn`, jobs `JAAAFFFF`, PROCs `PAAAFFFF`,
   datasets `HLQ.AAA.JAAAFFFF.DDNAME`, qualifier 3 = producing job (00 §6, 07 §3).
6. **Banner.** Every source member starts with the TerraFortuna sample-inventory banner.
7. **No filler.** Do not add components only to meet inventory counts (WC-INV-001).
8. **Synthetic data only.**

## Workflow
- Build: `python3 runtime/wcbuild.py all` (COBOL, DCLGEN, BMS) and `mvn -f java/pom.xml verify`.
- Test: `python3 runtime/wcrun.py golden` (golden trades) and `python3 -m pytest tests/`.
- Update `PROGRESS.md` with what you added and what remains.
- Commit messages: `<APP>: <what>` (for example `TRD: block allocation residual TRD-BR-021`).

By contributing you agree your contribution is licensed under Apache-2.0.
