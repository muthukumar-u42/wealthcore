      *================================================================*
      * CLIB5300 - FINRA CAT CUSTOMER EXTRACT (SIMULATED)              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLICATX STEP CX010. WRITES THE SIMULATED CAT CUSTOMER     *
      * FILE (CLICCATC, LRECL 400) TO &&CATRAW:                        *
      *   H HEADER   FIRM TFSIM001, FILE TYPE CATCUST, BUSINESS DATE  *
      *   C CUSTOMER ONE PER CLIENT ON CLIMAST:                        *
      *       CUSTOMER TYPE N NATURAL PERSON (IND, JNT)               *
      *                     E LEGAL ENTITY (ENT, TRST)                 *
      *       YEAR OF BIRTH FROM DOB FOR NATURAL PERSONS               *
      *       TIN TYPE AND TIN HASH (THE TIN IS NEVER SENT IN CLEAR)  *
      *       NAME, ADDRESS, CITIZENSHIP, RESIDENCE, STATUS, CIP       *
      *       FDID COUNT, ACTION A = CREATED ON THE BUSINESS DATE,    *
      *       U = MAINTAINED ON IT, BLANK = UNCHANGED                  *
      *   A FDID     ONE PER ACCOUNT WHOSE CLIENT IS ON CLIMAST:      *
      *       FDID = ACCOUNT NUMBER, FDID TYPE (ACCOUNT TYPE),        *
      *       REGISTRATION, STATUS, OPEN / STATUS DATES, BRANCH,      *
      *       ROLE OWN (ACCOUNT OWNER = CLIENT)                        *
      *   T TRAILER  CUSTOMER, FDID, TOTAL AND REJECT COUNTS          *
      * STEP CX020 SORT CLISCATX: HEADER, CUSTOMERS AND FDIDS BY      *
      * CUSTOMER, TRAILER -> WCL.CLI.JCLICATX.CATCUST(+1).             *
      * REJECTS (SEV 4):                                               *
      *   CLI-BR-001 CLIENT ID NOT CL + 8 DIGITS                      *
      *   CLI-BR-002 NATURAL PERSON WITHOUT DOB, CLIENT WITHOUT TIN   *
      *              HASH, CLIENT WITHOUT NAME, UNKNOWN CLIENT TYPE   *
      *   CLI-BR-002 ACCOUNT WHOSE CLIENT IS NOT ON CLIMAST (NOT      *
      *              REPORTED; HOUSE ACCOUNTS TYPE HO EXEMPT)          *
      * RESTART: RE-RUNNABLE (READ ONLY ON THE MASTERS).               *
      * RULES : CLI-BR-001, CLI-BR-002                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB5300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT CAT-FILE     ASSIGN TO CATRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CLT-FILE.
       01  CLTF-REC.
           05  CLTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  ACT-FILE.
       01  ACTF-REC.
           05  ACTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  CAT-FILE RECORDING MODE F.
       01  CAT-REC                      PIC X(400).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICCLNT.
       COPY CLICACCT.
       COPY CLICCATC.
       01  WS-FS-ACT                    PIC X(2).
       01  WS-FS-CLT                    PIC X(2).
       01  WS-CLT-TAB.
           05  WS-CLT-N                 PIC S9(4) COMP VALUE 0.
           05  WS-CLT-E OCCURS 5000 TIMES
                        ASCENDING KEY IS LT-CLIENT
                        INDEXED BY LX.
               10  LT-CLIENT            PIC X(10).
       01  WS-FOUND                     PIC X(1).
       01  WS-EOF-ACT                   PIC X(1) VALUE 'N'.
       01  WS-FDID-CNT                  PIC 9(4).
       01  WS-CNT-CUST                  PIC 9(8) VALUE 0.
       01  WS-CNT-FDID                  PIC 9(8) VALUE 0.
       01  WS-CNT-ADD                   PIC 9(8) VALUE 0.
       01  WS-CNT-UPD                   PIC 9(8) VALUE 0.
       01  WS-DISP-2                    PIC Z(7)9.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB5300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CLT-FILE ACT-FILE
           OPEN OUTPUT CAT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CLT NOT = '00' OR WS-FS-ACT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLICLNT/CLIACCT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-HEADER
           MOVE LOW-VALUES TO CLTF-KEY
           START CLT-FILE KEY IS NOT LESS THAN CLTF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL WS-EOF = 'Y'
               READ CLT-FILE NEXT INTO CLI-CLIENT-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-CUSTOMER
               END-IF
           END-PERFORM
           PERFORM 3000-FDIDS
           PERFORM 4000-TRAILER
           MOVE WS-CNT-CUST TO WS-DISP-2
           DISPLAY 'CLIB5300 CUSTOMERS           ' WS-DISP-2
           MOVE WS-CNT-FDID TO WS-DISP-2
           DISPLAY 'CLIB5300 FDIDS (ACCOUNTS)    ' WS-DISP-2
           MOVE WS-CNT-ADD TO WS-DISP-2
           DISPLAY 'CLIB5300 CUSTOMERS ADDED     ' WS-DISP-2
           MOVE WS-CNT-UPD TO WS-DISP-2
           DISPLAY 'CLIB5300 CUSTOMERS UPDATED   ' WS-DISP-2
           CLOSE CLT-FILE ACT-FILE CAT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-HEADER.
           INITIALIZE CLI-CAT-HEADER
           MOVE '1' TO CH-SORT-GROUP
           MOVE 'H' TO CH-REC-TYPE
           MOVE 'TFSIM001' TO CH-FIRM-ID
           MOVE 'CATCUST' TO CH-FILE-TYPE
           MOVE RX-BUS-DATE TO CH-BUS-DATE
           MOVE RX-RUN-ID TO CH-RUN-ID
           MOVE 'V1.0' TO CH-VERSION
           WRITE CAT-REC FROM CLI-CAT-HEADER.
       2000-CUSTOMER.
           INITIALIZE CLI-CAT-CUSTOMER
           MOVE '2' TO CU-SORT-GROUP
           MOVE 'C' TO CU-REC-TYPE
           MOVE CC-CLIENT-ID     TO CU-CUSTOMER-ID
           MOVE CC-CLIENT-TYPE   TO CU-CLIENT-TYPE
           MOVE CC-LAST-NAME     TO CU-LAST-NAME
           MOVE CC-FIRST-NAME    TO CU-FIRST-NAME
           MOVE CC-TIN-TYPE      TO CU-TIN-TYPE
           MOVE CC-TAX-ID-HASH   TO CU-TIN-HASH
           MOVE CC-CITIZENSHIP   TO CU-CITIZENSHIP
           MOVE CC-RESIDENCE     TO CU-RESIDENCE
           MOVE CC-ADDR-LINE1    TO CU-ADDR-LINE1
           MOVE CC-ADDR-CITY     TO CU-ADDR-CITY
           MOVE CC-ADDR-STATE    TO CU-ADDR-STATE
           MOVE CC-ADDR-ZIP      TO CU-ADDR-ZIP
           MOVE CC-STATUS        TO CU-CLIENT-STATUS
           MOVE CC-CIP-STATUS    TO CU-CIP-STATUS
           IF CC-DOB IS NUMERIC
               MOVE CC-DOB TO CU-DOB-OR-FORMATION
           END-IF
           IF CC-CREATED-DATE IS NUMERIC
               MOVE CC-CREATED-DATE TO CU-CREATED-DATE
           END-IF
           IF CC-LAST-MAINT-DATE IS NUMERIC
               MOVE CC-LAST-MAINT-DATE TO CU-LAST-MAINT-DATE
           END-IF
           EVALUATE CC-CLIENT-TYPE
               WHEN 'IND'
               WHEN 'JNT'
                   MOVE 'N' TO CU-CUSTOMER-TYPE
                   COMPUTE CU-YEAR-OF-BIRTH = CU-DOB-OR-FORMATION
                       / 10000
               WHEN 'ENT'
               WHEN 'TRST'
                   MOVE 'E' TO CU-CUSTOMER-TYPE
               WHEN OTHER
                   MOVE '?' TO CU-CUSTOMER-TYPE
                   PERFORM 2100-REJECT-TYPE
           END-EVALUATE
           IF CU-CREATED-DATE = RX-BUS-DATE
               MOVE 'A' TO CU-ACTION
               ADD 1 TO WS-CNT-ADD
           ELSE
               IF CU-LAST-MAINT-DATE = RX-BUS-DATE
                   MOVE 'U' TO CU-ACTION
                   MOVE 'Y' TO CU-UPDATE-FLAG
                   ADD 1 TO WS-CNT-UPD
               END-IF
           END-IF
           PERFORM 2200-VALIDATE
           PERFORM 2300-COUNT-FDIDS
           MOVE WS-FDID-CNT TO CU-FDID-COUNT
           WRITE CAT-REC FROM CLI-CAT-CUSTOMER
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-CNT-CUST
           ADD 1 TO WS-CTL-COUNT
           IF WS-CLT-N < 5000
               ADD 1 TO WS-CLT-N
               MOVE CC-CLIENT-ID TO LT-CLIENT(WS-CLT-N)
           END-IF.
      *> RULE CLI-BR-002 CLIENT TYPE IND / JNT / ENT / TRST
       2100-REJECT-TYPE.
           MOVE 'CLI-BR-002'  TO ER-RULE-ID
           MOVE 4             TO ER-SEVERITY
           MOVE CC-CLIENT-ID  TO ER-RECORD-KEY
           MOVE 'CC-CLIENT-TYPE' TO ER-FIELD-NAME
           MOVE CC-CLIENT-TYPE TO ER-FIELD-VALUE
           MOVE 'UNKNOWN CLIENT TYPE - CAT CUSTOMER TYPE ?'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
      *> RULE CLI-BR-001 CLIENT ID = CL + 8 DIGITS
      *> RULE CLI-BR-002 NAME, DOB AND TIN ARE MANDATORY CUSTOMER DATA
       2200-VALIDATE.
           IF CC-CLIENT-ID(1:2) NOT = 'CL'
              OR CC-CLIENT-ID(3:8) NOT NUMERIC
               MOVE 'CLI-BR-001'  TO ER-RULE-ID
               MOVE 4             TO ER-SEVERITY
               MOVE CC-CLIENT-ID  TO ER-RECORD-KEY
               MOVE 'CC-CLIENT-ID' TO ER-FIELD-NAME
               MOVE CC-CLIENT-ID  TO ER-FIELD-VALUE
               MOVE 'CLIENT ID NOT CL + 8 DIGITS' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF CU-CUSTOMER-TYPE = 'N' AND CU-DOB-OR-FORMATION = 0
               MOVE 'CLI-BR-002'  TO ER-RULE-ID
               MOVE 4             TO ER-SEVERITY
               MOVE CC-CLIENT-ID  TO ER-RECORD-KEY
               MOVE 'CC-DOB'      TO ER-FIELD-NAME
               MOVE 'DATE OF BIRTH MISSING FOR NATURAL PERSON'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF CC-TAX-ID-HASH = SPACES OR CC-TAX-ID-HASH = LOW-VALUES
               MOVE 'CLI-BR-002'  TO ER-RULE-ID
               MOVE 4             TO ER-SEVERITY
               MOVE CC-CLIENT-ID  TO ER-RECORD-KEY
               MOVE 'CC-TAX-ID-HASH' TO ER-FIELD-NAME
               MOVE 'TIN HASH MISSING' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF CC-LAST-NAME = SPACES OR CC-LAST-NAME = LOW-VALUES
               MOVE 'CLI-BR-002'  TO ER-RULE-ID
               MOVE 4             TO ER-SEVERITY
               MOVE CC-CLIENT-ID  TO ER-RECORD-KEY
               MOVE 'CC-LAST-NAME' TO ER-FIELD-NAME
               MOVE 'LEGAL NAME MISSING' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       2300-COUNT-FDIDS.
           MOVE 0 TO WS-FDID-CNT
           MOVE LOW-VALUES TO ACTF-KEY
           START ACT-FILE KEY IS NOT LESS THAN ACTF-KEY
               INVALID KEY CONTINUE
               NOT INVALID KEY
                   PERFORM UNTIL WS-EOF-ACT = 'Y'
                       READ ACT-FILE NEXT INTO CLI-ACCOUNT-REC
                           AT END MOVE 'Y' TO WS-EOF-ACT
                       END-READ
                       IF WS-EOF-ACT NOT = 'Y'
                          AND AC-CLIENT-ID = CC-CLIENT-ID
                           ADD 1 TO WS-FDID-CNT
                       END-IF
                   END-PERFORM
           END-START
           MOVE 'N' TO WS-EOF-ACT.
       3000-FDIDS.
           MOVE LOW-VALUES TO ACTF-KEY
           START ACT-FILE KEY IS NOT LESS THAN ACTF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF-ACT
           END-START
           PERFORM UNTIL WS-EOF-ACT = 'Y'
               READ ACT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-EOF-ACT
               END-READ
               IF WS-EOF-ACT NOT = 'Y'
                   PERFORM 3100-FDID
               END-IF
           END-PERFORM.
      *> RULE CLI-BR-002 EVERY ACCOUNT BELONGS TO A CLIENT ON CLIMAST
       3100-FDID.
           MOVE 'N' TO WS-FOUND
      *>    CLIENT IDS ARE LOADED IN CLIMAST KEY ORDER, SO A BINARY
      *>    SEARCH IS VALID; A LINEAR SEARCH KEEPS IT SIMPLE
           PERFORM VARYING LX FROM 1 BY 1 UNTIL LX > WS-CLT-N
               IF LT-CLIENT(LX) = AC-CLIENT-ID
                   MOVE 'Y' TO WS-FOUND
               END-IF
           END-PERFORM
           IF WS-FOUND = 'N'
               IF AC-ACCT-TYPE NOT = 'HO'
                   MOVE 'CLI-BR-002'  TO ER-RULE-ID
                   MOVE 4             TO ER-SEVERITY
                   MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'AC-CLIENT-ID' TO ER-FIELD-NAME
                   MOVE AC-CLIENT-ID  TO ER-FIELD-VALUE
                   MOVE 'ACCOUNT CLIENT NOT ON CLIMAST - NO FDID'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
               EXIT PARAGRAPH
           END-IF
           INITIALIZE CLI-CAT-FDID
           MOVE '3' TO CF-SORT-GROUP
           MOVE 'A' TO CF-REC-TYPE
           MOVE AC-CLIENT-ID    TO CF-CUSTOMER-ID
           MOVE AC-ACCOUNT-NO   TO CF-FDID
           MOVE AC-ACCT-TYPE    TO CF-FDID-TYPE
           MOVE AC-REGISTRATION TO CF-REGISTRATION
           MOVE AC-ACCT-TYPE    TO CF-ACCT-TYPE
           MOVE AC-STATUS       TO CF-ACCT-STATUS
           IF AC-OPEN-DATE IS NUMERIC
               MOVE AC-OPEN-DATE TO CF-OPEN-DATE
           END-IF
           IF AC-STATUS-DATE IS NUMERIC
               MOVE AC-STATUS-DATE TO CF-STATUS-DATE
           END-IF
           MOVE AC-BRANCH       TO CF-BRANCH
           MOVE 'OWN'           TO CF-ROLE
           WRITE CAT-REC FROM CLI-CAT-FDID
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-CNT-FDID.
       4000-TRAILER.
           INITIALIZE CLI-CAT-TRAILER
           MOVE '4' TO CZ-SORT-GROUP
           MOVE 'T' TO CZ-REC-TYPE
           MOVE 'TFSIM001' TO CZ-FIRM-ID
           MOVE RX-BUS-DATE TO CZ-BUS-DATE
           MOVE WS-CNT-CUST TO CZ-CUSTOMER-CNT
           MOVE WS-CNT-FDID TO CZ-FDID-CNT
           COMPUTE CZ-TOTAL-CNT = WS-CNT-CUST + WS-CNT-FDID + 2
           MOVE WS-REJECT-CNT TO CZ-REJECT-CNT
           WRITE CAT-REC FROM CLI-CAT-TRAILER.
       COPY WCPSTD.
