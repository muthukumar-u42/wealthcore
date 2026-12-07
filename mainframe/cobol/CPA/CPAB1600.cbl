      *================================================================*
      * CPAB1600 - RECORD-DATE HOLDER SNAPSHOT                         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCPARCDT STEP CR010 (POS-EOD 19:10 ET, AFTER JPOSSDRL HAS  *
      * ROLLED TODAY'S JSTLSETL SETTLEMENTS INTO PM-SD-QTY). FOR EVERY *
      * CONFIRMD EVENT WHOSE RECORD DATE IS TODAY, EVERY ACCOUNT WITH  *
      * A POSITIVE SETTLED POSITION IN THE SECURITY IS WRITTEN TO      *
      * WCx.CPA.HOLDSNAP.KSDS (HOLDERS OF RECORD = SETTLED POSITION AT *
      * EOD OF THE RECORD DATE, CPA-BR-010 / CPA-BR-012). THE EVENT    *
      * MOVES TO SNAPPED WITH THE HOLDER COUNT AND ELIGIBLE TOTAL.     *
      *   ANNOUNCD EVENT AT ITS RECORD DATE -> RC 4, NO SNAPSHOT       *
      *            (CPA-BR-001: ONLY CONFIRMED EVENTS ARE PROCESSED)   *
      *   CONFIRMD EVENT WHOSE RECORD DATE HAS PASSED -> RC 8 (MISSED  *
      *            SNAPSHOT, ENTITLEMENTS CANNOT BE COMPUTED)          *
      * RESTART: RE-RUNNABLE; AN EXISTING SNAPSHOT ROW IS KEPT.        *
      * I-O  : CPAEVNT, CPAHSNP   READ: POSMAST                        *
      * RULES: CPA-BR-001, CPA-BR-010, CPA-BR-012                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CPAB1600.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EVT-FILE     ASSIGN TO CPAEVNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS EVF-KEY FILE STATUS IS WS-FS-EV.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT SNAP-FILE    ASSIGN TO CPAHSNP
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS HSF-KEY FILE STATUS IS WS-FS-HS.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  EVT-FILE.
       01  EVF-REC.
           05  EVF-KEY                  PIC X(16).
           05  FILLER                   PIC X(224).
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  SNAP-FILE.
       01  HSF-REC.
           05  HSF-KEY                  PIC X(26).
           05  FILLER                   PIC X(74).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CPACEVNT.
       COPY POSCPOSM.
       COPY CPACHSNP.
       01  WS-FS-EV                     PIC X(2).
       01  WS-FS-PM                     PIC X(2).
       01  WS-FS-HS                     PIC X(2).
       01  WS-EV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PM-EOF                    PIC X(1).
       01  WS-E-QTY                     PIC Z(12)9.9999.
       01  WS-CNT.
           05  WS-EVENTS                PIC 9(7) VALUE 0.
           05  WS-HOLDERS               PIC 9(7) VALUE 0.
           05  WS-KEPT                  PIC 9(7) VALUE 0.
           05  WS-NOT-CONF              PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CPAB1600' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O EVT-FILE SNAP-FILE
           OPEN INPUT POS-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-EV NOT = '00' OR WS-FS-PM NOT = '00'
              OR WS-FS-HS NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CPAEVNT / POSMAST / CPAHSNP'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE LOW-VALUES TO EVF-KEY
           START EVT-FILE KEY IS NOT LESS THAN EVF-KEY
               INVALID KEY MOVE 'Y' TO WS-EV-EOF
           END-START
           PERFORM UNTIL WS-EV-EOF = 'Y'
               READ EVT-FILE NEXT INTO CPA-EVENT-REC
                   AT END MOVE 'Y' TO WS-EV-EOF
               END-READ
               IF WS-EV-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-ONE-EVENT
               END-IF
           END-PERFORM
           DISPLAY 'CPAB1600 EVENTS READ ' WS-READ-CNT ' SNAPPED '
                   WS-EVENTS ' HOLDERS ' WS-HOLDERS ' ALREADY SNAPPED '
                   WS-KEPT ' NOT CONFIRMED ' WS-NOT-CONF
           MOVE WS-HOLDERS TO WS-CTL-COUNT
           CLOSE EVT-FILE SNAP-FILE POS-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-ONE-EVENT.
           EVALUATE TRUE
               WHEN EV-RECORD-DATE = RX-BUS-DATE AND EV-CONFIRMED
                   PERFORM 2000-SNAPSHOT
      *> RULE CPA-BR-001 AN UNCONFIRMED EVENT IS NOT PROCESSED
               WHEN EV-RECORD-DATE = RX-BUS-DATE AND EV-ANNOUNCED
                   ADD 1 TO WS-NOT-CONF
                   MOVE 'CPA-BR-001' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE EV-EVENT-ID TO ER-RECORD-KEY
                   MOVE 'EV-STATUS' TO ER-FIELD-NAME
                   MOVE EV-STATUS TO ER-FIELD-VALUE
                   MOVE 'RECORD DATE REACHED, EVENT NOT CONFIRMED'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   DISPLAY 'CPAB1600 ' EV-EVENT-ID ' NOT CONFIRMED - '
                           'NO SNAPSHOT'
               WHEN EV-RECORD-DATE < RX-BUS-DATE AND EV-CONFIRMED
                   MOVE 'CPA-BR-012' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE EV-EVENT-ID TO ER-RECORD-KEY
                   MOVE 'EV-RECORD-DATE' TO ER-FIELD-NAME
                   MOVE EV-RECORD-DATE TO ER-FIELD-VALUE
                   MOVE 'RECORD DATE PASSED WITHOUT A HOLDER SNAPSHOT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               WHEN EV-RECORD-DATE = RX-BUS-DATE
                    AND (EV-SNAPPED OR EV-ENTITLED OR EV-PAID)
                   ADD 1 TO WS-KEPT
           END-EVALUATE.
      *> RULE CPA-BR-012 ENTITLEMENT BASIS = RECORD-DATE SETTLED QTY
       2000-SNAPSHOT.
           MOVE 0 TO EV-HOLDER-CNT EV-ELIG-TOTAL
           MOVE 'N' TO WS-PM-EOF
           MOVE LOW-VALUES TO PMF-KEY
           START POS-FILE KEY IS NOT LESS THAN PMF-KEY
               INVALID KEY MOVE 'Y' TO WS-PM-EOF
           END-START
           PERFORM UNTIL WS-PM-EOF = 'Y'
               READ POS-FILE NEXT INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-PM-EOF
               END-READ
               IF WS-PM-EOF NOT = 'Y'
                  AND PM-SECURITY-ID = EV-SECURITY-ID
                  AND PM-SD-QTY > 0
                   PERFORM 2100-ONE-HOLDER
               END-IF
           END-PERFORM
           MOVE 'SNAPPED ' TO EV-STATUS
           MOVE RX-BUS-DATE TO EV-STATUS-DATE
           MOVE RX-RUN-ID TO EV-LAST-RUN-ID
           MOVE CPA-EVENT-REC TO EVF-REC
           REWRITE EVF-REC
           IF WS-FS-EV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CPAEVNT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-EVENTS WS-WRITE-CNT
           MOVE EV-ELIG-TOTAL TO WS-E-QTY
           DISPLAY 'CPAB1600 ' EV-EVENT-ID ' ' EV-SECURITY-ID
                   ' RECORD ' EV-RECORD-DATE ' HOLDERS ' EV-HOLDER-CNT
                   ' ELIGIBLE ' WS-E-QTY.
       2100-ONE-HOLDER.
           INITIALIZE CPA-HOLDSNAP-REC
           MOVE EV-EVENT-ID    TO HS-EVENT-ID
           MOVE PM-ACCOUNT-NO  TO HS-ACCOUNT-NO
           MOVE HS-KEY TO HSF-KEY
           READ SNAP-FILE INTO CPA-HOLDSNAP-REC
               INVALID KEY MOVE '23' TO WS-FS-HS
           END-READ
           IF WS-FS-HS = '00'
               ADD 1 TO EV-HOLDER-CNT
               ADD HS-SETTLED-QTY TO EV-ELIG-TOTAL
               EXIT PARAGRAPH
           END-IF
           INITIALIZE CPA-HOLDSNAP-REC
           MOVE EV-EVENT-ID    TO HS-EVENT-ID
           MOVE PM-ACCOUNT-NO  TO HS-ACCOUNT-NO
           MOVE PM-SECURITY-ID TO HS-SECURITY-ID
           MOVE PM-SD-QTY      TO HS-SETTLED-QTY
           MOVE PM-TD-QTY      TO HS-TD-QTY
           MOVE EV-RECORD-DATE TO HS-RECORD-DATE
           MOVE RX-RUN-ID      TO HS-RUN-ID
           MOVE CPA-HOLDSNAP-REC TO HSF-REC
           WRITE HSF-REC
           IF WS-FS-HS NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON CPAHSNP' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO EV-HOLDER-CNT WS-HOLDERS WS-WRITE-CNT
           ADD PM-SD-QTY TO EV-ELIG-TOTAL WS-CTL-AMOUNT
           MOVE PM-SD-QTY TO WS-E-QTY
           DISPLAY 'CPAB1600 HOLDER ' EV-EVENT-ID ' ' PM-ACCOUNT-NO
                   ' ' PM-SECURITY-ID ' SETTLED ' WS-E-QTY.
       COPY WCPSTD.
