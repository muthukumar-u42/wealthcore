      *================================================================*
      * WCERRREC - REJECT / ERROR RECORD (LRECL 400)  ...REJECTS(+1)   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULES: BO-006, WC-NFR-004 (NO SILENT DROPS)                    *
      *================================================================*
       01  WC-ERROR-REC.
           05  ER-REC-TYPE              PIC X(2)  VALUE 'ER'.
           05  ER-BUS-DATE              PIC 9(8).
           05  ER-RUN-ID                PIC X(16).
           05  ER-JOB                   PIC X(8).
           05  ER-PROGRAM               PIC X(8).
           05  ER-RULE-ID               PIC X(12).
           05  ER-SEVERITY              PIC 9(2).
               88  ER-SEV-INFO              VALUE 00.
               88  ER-SEV-WARN              VALUE 04.
               88  ER-SEV-ERROR             VALUE 08.
               88  ER-SEV-SEVERE            VALUE 12.
           05  ER-RECORD-KEY            PIC X(40).
           05  ER-FIELD-NAME            PIC X(30).
           05  ER-FIELD-VALUE           PIC X(40).
           05  ER-MESSAGE               PIC X(120).
           05  ER-TIMESTAMP             PIC X(26).
           05  FILLER                   PIC X(88).
