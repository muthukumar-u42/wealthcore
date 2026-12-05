# WealthCore build progress

Status: Phase 1 is in progress. Work is committed locally only, because GitHub push is blocked (see Blockers).

## Next phase starts here
1. Run the environment setup below.
2. Continue the Phase 1 golden-path COBOL. Done so far: shared subroutines WCSU0010-0040, REFU0010/0300/0310/0400, FEEU1300, CLIU1010, TRDU2310/2320.
   Next: ORDB1000/1100/1300, then TRDB1400/2100/2300/2500/4100/6100, STLB1100/3100/5200/5400, POSB1200, CSHB2200, GLXB2000/5300, FEEB1300, ADVB1100/3000, RECB1100/1900, REFB1500.
3. Python runtime: runtime/wcrt (copybook codec done), then JCL executor, GDG catalog, IDCAMS/VSAM, SORT, landing, wcrun.py.
4. Seed data, then the golden run GT-001/002/003 against documentation/srs/golden-values.json.
5. Java parent POM, shared libraries, ORDSP001 wrapper.

## Environment setup (fresh box)
    sudo apt-get install -y gnucobol3 libdb-dev postgresql-16 postgresql-plpython3-16 openjdk-21-jdk
    sudo pg_createcluster 16 main --port 5433 && sudo pg_ctlcluster 16 main start
    # GixSQL: build from source (see the notes in /workspace/wealthcore-notes, or THIRD-PARTY-NOTICES); configure with CXXFLAGS="-include cstdint"
    # Maven 3.9.9 is in /opt/maven (add it to PATH)
    cobc -m -std=ibm -I mainframe/copybooks <prog>.cbl

## Open issues
- Errata E-01: WCTRDREC used length (fixed, documented in volume 01).
- Push is blocked: there is no sanctioned GitHub path from this box (no gh login, Cursor's GitHub tools cannot create repos).
