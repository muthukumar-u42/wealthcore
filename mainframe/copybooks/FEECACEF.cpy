      *================================================================*
      * FEECACEF - ACCOUNT FEE LEDGER (FEEB4100..FEEB4300)             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 120, KEY AE-KEY = ACCOUNT + FEE TYPE + PERIOD.           *
      * WCL.FEE.ACCTFEE.KSDS: ONE RECORD PER ACCOUNT, ACCOUNT FEE TYPE *
      * AND PERIOD. AE-FEE-TYPE IRAC IRA CUSTODIAL FEE (PERIOD YYYY),  *
      * PAPR PAPER STATEMENT FEE (PERIOD YYYYMM), INAC INACTIVITY.     *
      * AE-STATUS: CHRG CHARGED (DEBITED), WAIV WAIVED, INSF NOT       *
      * ENOUGH CASH / SWEEP (TRIED AGAIN ON LATER DAYS), NONE NO FEE.  *
      *================================================================*
       01  FEE-ACCTFEE-REC.
           05  AE-KEY.
               10  AE-ACCOUNT-NO        PIC X(10).
               10  AE-FEE-TYPE          PIC X(4).
               10  AE-PERIOD            PIC X(6).
           05  AE-HOUSEHOLD-ID          PIC X(10).
           05  AE-STATUS                PIC X(4).
           05  AE-BUS-DATE              PIC 9(8).
           05  AE-FIRST-DATE            PIC 9(8).
           05  AE-HH-AUM                PIC S9(13)V99 COMP-3.
           05  AE-FEE                   PIC S9(13)V99 COMP-3.
           05  AE-CHARGED               PIC S9(13)V99 COMP-3.
           05  AE-MOVE-ID               PIC X(16).
           05  AE-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(14).
