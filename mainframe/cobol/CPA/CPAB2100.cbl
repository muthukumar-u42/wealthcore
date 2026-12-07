      *================================================================*
      * CPAB2100 - CASH DIVIDEND ENTITLEMENTS AND WITHHOLDING          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCPAENTL STEP CE010 (POS-EOD 19:15 ET, AFTER JCPARCDT).    *
      * FOR EVERY SNAPPED CASH DIVIDEND (CDIV) EVENT, ONE ENTITLEMENT  *
      * PER RECORD-DATE HOLDER ON WCx.CPA.ENTL.KSDS:                   *
      *   GROSS = ROUND-HALF-UP(ELIGIBLE QTY X RATE, 2) PER ACCOUNT    *
      *           POSITION, NOT PER LOT (CPA-BR-020)                   *
      *   WITHHOLDING (CPA-BR-021), FIRST MATCH WINS:                  *
      *     IRA ACCOUNT (TYPE IR)            -> EXEMPT (IRA , 0%)      *
      *     CLIENT FLAG BKUP (NO CERT. W-9)  -> BACKUP WHT_BACKUP_PCT  *
      *     CLIENT FLAG NRA (NO VALID W-8)   -> NRA WHT_NRA_PCT        *
      *     NON-US WITH VALID W-8BEN         -> TREATY RATE OF THE     *
      *        RESIDENCE COUNTRY (WHT_TREATY_CC), ELSE NRA 30%         *
      *     OTHERWISE                        -> NONE                   *
      *   WHT = ROUND-HALF-UP(GROSS X RATE, 2), NET = GROSS - WHT.     *
      *   ACCOUNT OR CLIENT MISSING -> BACKUP RATE (CONSERVATIVE) AND  *
      *     RC 4 FOR TAX OPERATIONS.                                   *
      * THE EVENT MOVES TO ENTITLED WITH THE GROSS / WHT TOTALS.       *
      * GL (CPA-BR-050, EVENT CPADIVRC, ONE REQUEST PER EVENT): THE    *
      * RECORD-DATE ACCRUAL DR 1100-00 DIVIDENDS RECEIVABLE / CR       *
      * 2280-00 DISTRIBUTIONS PAYABLE (CLEARED ON THE PAY DATE BY      *
      * JCPAPAYD, SO 2200-00 ALWAYS EQUALS THE CSH FREE CREDITS).      *
      * RESTART: RE-RUNNABLE; AN EXISTING ENTITLEMENT IS KEPT AND ONLY *
      * COUNTED INTO THE EVENT TOTALS.                                 *
      * I-O  : CPAEVNT, CPAENTL   OUT: GLPOSTIN(+1) (GLX.IN.CPA)       *
      * READ : CPAHSNP, CLIACCT, CLICLNT,                              *
      *        REFPARM (REFU0400)                                      *
      * RULES: CPA-BR-020, CPA-BR-021, CPA-BR-050                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CPAB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EVT-FILE     ASSIGN TO CPAEVNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS EVF-KEY FILE STATUS IS WS-FS-EV.
           SELECT SNAP-FILE    ASSIGN TO CPAHSNP
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS HSF-KEY FILE STATUS IS WS-FS-HS.
           SELECT ENTL-FILE    ASSIGN TO CPAENTL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ENF-KEY FILE STATUS IS WS-FS-EN.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT CLNT-FILE    ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CLF-KEY FILE STATUS IS WS-FS-CL.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
               ORGANIZATION IS SEQUENTIAL.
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
       FD  SNAP-FILE.
       01  HSF-REC.
           05  HSF-KEY                  PIC X(26).
           05  FILLER                   PIC X(74).
       FD  ENTL-FILE.
       01  ENF-REC.
           05  ENF-KEY                  PIC X(26).
           05  FILLER                   PIC X(174).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  CLNT-FILE.
       01  CLF-REC.
           05  CLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CPACEVNT.
       COPY CPACHSNP.
       COPY CPACENTL.
       COPY CLICACCT.
       COPY CLICCLNT.
       COPY REFCPLNK.
       COPY GLXCPOST.
       01  WS-RUN-GROSS                 PIC S9(13)V99 COMP-3.
       01  WS-FS-EV                     PIC X(2).
       01  WS-FS-HS                     PIC X(2).
       01  WS-FS-EN                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-CL                     PIC X(2).
       01  WS-EV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-HS-EOF                    PIC X(1).
       01  WS-BACKUP-PCT                PIC S9(3)V9(4) COMP-3.
       01  WS-NRA-PCT                   PIC S9(3)V9(4) COMP-3.
       01  WS-RATE-PCT                  PIC S9(3)V9(4) COMP-3.
       01  WS-WHT-CODE                  PIC X(4).
       01  WS-E-AMT                     PIC Z(10)9.99.
       01  WS-E-AMT2                    PIC Z(10)9.99.
       01  WS-E-AMT3                    PIC Z(10)9.99.
       01  WS-E-QTY                     PIC Z(12)9.9999.
       01  WS-E-PCT                     PIC ZZ9.99.
       01  WS-CNT.
           05  WS-EVENTS                PIC 9(7) VALUE 0.
           05  WS-NEW                   PIC 9(7) VALUE 0.
           05  WS-KEPT                  PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CPAB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O EVT-FILE ENTL-FILE
           OPEN INPUT SNAP-FILE ACCT-FILE CLNT-FILE
           OPEN OUTPUT GLPOST-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-EV NOT = '00' OR WS-FS-EN NOT = '00'
              OR WS-FS-HS NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-CL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CPA / CLI FILES'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'WHT_BACKUP_PCT' TO PP-PARAM-ID
           PERFORM 0100-PARAM
           MOVE PP-VALUE TO WS-BACKUP-PCT
           MOVE 'WHT_NRA_PCT' TO PP-PARAM-ID
           PERFORM 0100-PARAM
           MOVE PP-VALUE TO WS-NRA-PCT
           PERFORM 9520-POST-HEADER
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
                   IF EV-SNAPPED AND EV-CASH-DIV
                       PERFORM 1000-ONE-EVENT
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 9530-POST-TRAILER
           DISPLAY 'CPAB2100 EVENTS READ ' WS-READ-CNT ' ENTITLED '
                   WS-EVENTS ' NEW ENTITLEMENTS ' WS-NEW
                   ' ALREADY ON FILE ' WS-KEPT
           MOVE WS-NEW TO WS-CTL-COUNT
           CLOSE EVT-FILE ENTL-FILE SNAP-FILE ACCT-FILE CLNT-FILE
                 GLPOST-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       0100-PARAM.
           MOVE RX-BUS-DATE TO PP-AS-OF-DATE
           CALL 'REFU0400' USING REF-PARM-PARMS
           IF NOT PP-OK
               MOVE 'U0102' TO RX-ABEND-CODE
               STRING 'REF PARAMETER MISSING: ' PP-PARAM-ID
                   DELIMITED BY SIZE INTO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
      *----------------------------------------------------------------*
       1000-ONE-EVENT.
           MOVE 0 TO EV-GROSS-TOTAL EV-WHT-TOTAL WS-RUN-GROSS
           MOVE 'N' TO WS-HS-EOF
           MOVE EV-EVENT-ID TO HSF-KEY(1:16)
           MOVE LOW-VALUES  TO HSF-KEY(17:10)
           START SNAP-FILE KEY IS NOT LESS THAN HSF-KEY
               INVALID KEY MOVE 'Y' TO WS-HS-EOF
           END-START
           PERFORM UNTIL WS-HS-EOF = 'Y'
               READ SNAP-FILE NEXT INTO CPA-HOLDSNAP-REC
                   AT END MOVE 'Y' TO WS-HS-EOF
               END-READ
               IF WS-HS-EOF NOT = 'Y'
                   IF HS-EVENT-ID NOT = EV-EVENT-ID
                       MOVE 'Y' TO WS-HS-EOF
                   ELSE
                       PERFORM 2000-ONE-HOLDER
                   END-IF
               END-IF
           END-PERFORM
           IF WS-RUN-GROSS NOT = 0
               PERFORM 4000-GL-ACCRUAL
           END-IF
           MOVE 'ENTITLED' TO EV-STATUS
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
           MOVE EV-GROSS-TOTAL TO WS-E-AMT
           MOVE EV-WHT-TOTAL TO WS-E-AMT2
           DISPLAY 'CPAB2100 ' EV-EVENT-ID ' ' EV-SECURITY-ID
                   ' PAY ' EV-PAY-DATE ' GROSS ' WS-E-AMT
                   ' WITHHELD ' WS-E-AMT2.
      *> RULE CPA-BR-020 GROSS PER ACCOUNT POSITION
       2000-ONE-HOLDER.
           MOVE HS-KEY TO ENF-KEY
           READ ENTL-FILE INTO CPA-ENTL-REC
               INVALID KEY MOVE '23' TO WS-FS-EN
           END-READ
           IF WS-FS-EN = '00'
               ADD EN-GROSS-CASH TO EV-GROSS-TOTAL
               ADD EN-WHT-AMOUNT TO EV-WHT-TOTAL
               ADD 1 TO WS-KEPT
               EXIT PARAGRAPH
           END-IF
           INITIALIZE CPA-ENTL-REC
           MOVE HS-EVENT-ID    TO EN-EVENT-ID
           MOVE HS-ACCOUNT-NO  TO EN-ACCOUNT-NO
           MOVE HS-SECURITY-ID TO EN-SECURITY-ID
           MOVE EV-EVENT-TYPE  TO EN-EVENT-TYPE
           MOVE HS-SETTLED-QTY TO EN-ELIGIBLE-QTY
           MOVE 0              TO EN-ENTITLED-QTY EN-FRAC-QTY
                                  EN-CIL-AMOUNT
           COMPUTE EN-GROSS-CASH ROUNDED = HS-SETTLED-QTY * EV-RATE
           PERFORM 3000-WITHHOLDING
           MOVE WS-WHT-CODE    TO EN-WHT-CODE
           MOVE WS-RATE-PCT    TO EN-WHT-RATE
           COMPUTE EN-WHT-AMOUNT ROUNDED =
                   EN-GROSS-CASH * WS-RATE-PCT / 100
           COMPUTE EN-NET-CASH = EN-GROSS-CASH - EN-WHT-AMOUNT
           MOVE EV-PAY-DATE    TO EN-PAY-DATE
           MOVE 'CALC'         TO EN-STATUS
           MOVE RX-BUS-DATE    TO EN-CALC-DATE
           MOVE RX-RUN-ID      TO EN-RUN-ID
           MOVE CPA-ENTL-REC   TO ENF-REC
           WRITE ENF-REC
           IF WS-FS-EN NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON CPAENTL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD EN-GROSS-CASH TO EV-GROSS-TOTAL WS-CTL-AMOUNT
                                WS-RUN-GROSS
           ADD EN-WHT-AMOUNT TO EV-WHT-TOTAL
           ADD 1 TO WS-NEW WS-WRITE-CNT
           MOVE EN-ELIGIBLE-QTY TO WS-E-QTY
           MOVE EN-GROSS-CASH TO WS-E-AMT
           MOVE EN-WHT-AMOUNT TO WS-E-AMT2
           MOVE EN-NET-CASH TO WS-E-AMT3
           MOVE WS-RATE-PCT TO WS-E-PCT
           DISPLAY 'CPAB2100 ENTL ' EN-EVENT-ID ' ' EN-ACCOUNT-NO ' '
                   WS-E-QTY ' GROSS ' WS-E-AMT ' ' EN-WHT-CODE ' '
                   WS-E-PCT '% WHT ' WS-E-AMT2 ' NET ' WS-E-AMT3.
      *> RULE CPA-BR-021 WITHHOLDING: IRA EXEMPT, BACKUP, NRA / TREATY
       3000-WITHHOLDING.
           MOVE 'NONE' TO WS-WHT-CODE
           MOVE 0 TO WS-RATE-PCT
           MOVE HS-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   PERFORM 3900-NO-TAX-STATUS
                   EXIT PARAGRAPH
           END-READ
           IF AC-ACCT-TYPE = 'IR'
               MOVE 'IRA ' TO WS-WHT-CODE
               EXIT PARAGRAPH
           END-IF
           MOVE AC-CLIENT-ID TO CLF-KEY
           READ CLNT-FILE INTO CLI-CLIENT-REC
               INVALID KEY
                   PERFORM 3900-NO-TAX-STATUS
                   EXIT PARAGRAPH
           END-READ
           EVALUATE TRUE
               WHEN CC-WH-BACKUP
                   MOVE 'BKUP' TO WS-WHT-CODE
                   MOVE WS-BACKUP-PCT TO WS-RATE-PCT
               WHEN CC-WH-NRA
                   MOVE 'NRA ' TO WS-WHT-CODE
                   MOVE WS-NRA-PCT TO WS-RATE-PCT
               WHEN CC-CITIZENSHIP NOT = 'US'
                    AND CC-RESIDENCE NOT = 'US'
                   INITIALIZE REF-PARM-PARMS
                   STRING 'WHT_TREATY_' CC-RESIDENCE
                       DELIMITED BY SIZE INTO PP-PARAM-ID
                   MOVE RX-BUS-DATE TO PP-AS-OF-DATE
                   CALL 'REFU0400' USING REF-PARM-PARMS
                   IF PP-OK
                       MOVE 'TRTY' TO WS-WHT-CODE
                       MOVE PP-VALUE TO WS-RATE-PCT
                   ELSE
                       MOVE 'NRA ' TO WS-WHT-CODE
                       MOVE WS-NRA-PCT TO WS-RATE-PCT
                   END-IF
           END-EVALUATE.
       3900-NO-TAX-STATUS.
           MOVE 'BKUP' TO WS-WHT-CODE
           MOVE WS-BACKUP-PCT TO WS-RATE-PCT
           MOVE 'CPA-BR-021' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE SPACES TO ER-RECORD-KEY
           STRING HS-EVENT-ID ' ' HS-ACCOUNT-NO
               DELIMITED BY SIZE INTO ER-RECORD-KEY
           MOVE 'AC-ACCOUNT-NO' TO ER-FIELD-NAME
           MOVE HS-ACCOUNT-NO TO ER-FIELD-VALUE
           MOVE 'NO ACCOUNT / CLIENT TAX STATUS - BACKUP RATE USED'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
      *> RULE CPA-BR-050 RECORD-DATE ACCRUAL OF THE DISTRIBUTION
       4000-GL-ACCRUAL.
           MOVE SPACES TO GLX-POST-REQ
           INITIALIZE GP-AMOUNTS
           MOVE 'PR'           TO GP-REC-TYPE
           MOVE 'CPA'          TO GP-SOURCE-APP
           MOVE 'CPADIVRC'     TO GP-EVENT
           MOVE 'ZZ'           TO GP-PRODUCT
           MOVE ' '            TO GP-CAPACITY
           MOVE '000000'       TO GP-COST-CTR
           MOVE EV-EVENT-ID    TO GP-TRADE-ID
           MOVE EV-SECURITY-ID TO GP-SOURCE-REF
           MOVE RX-BUS-DATE    TO GP-BUS-DATE
           MOVE EV-RECORD-DATE TO GP-ORIG-DATE
           MOVE RX-RUN-ID      TO GP-RUN-ID
           MOVE 'N'            TO GP-REVERSAL-IND
           MOVE WS-RUN-GROSS   TO GP-AMT-PRINCIPAL
           PERFORM 9510-WRITE-POST.
       COPY WCPOSTP.
       COPY WCPSTD.
