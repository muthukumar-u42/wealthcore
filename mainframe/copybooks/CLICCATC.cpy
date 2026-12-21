      *================================================================*
      * CLICCATC - CAT CUSTOMER EXTRACT WCL.CLI.JCLICATX.CATCUST       *
      *            LRECL 400 (SIMULATED FINRA CAT CUSTOMER FILE)       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * WRITTEN BY CLIB5300 (JCLICATX), SORTED BY CLISCATX. RECORDS:   *
      *   H FILE HEADER   (SORT GROUP 1)                               *
      *   C CUSTOMER      (SORT GROUP 2) ONE PER CLIENT                *
      *   A FDID / ACCOUNT (SORT GROUP 3) ONE PER ACCOUNT OF A CLIENT  *
      *   T FILE TRAILER  (SORT GROUP 4) WITH RECORD COUNTS            *
      * THE TIN IS NEVER SENT IN CLEAR: CC-TAX-ID-HASH IS REPORTED.    *
      *================================================================*
       01  CLI-CAT-REC.
           05  CT-SORT-GROUP            PIC X(1).
           05  CT-REC-TYPE              PIC X(1).
           05  CT-BODY                  PIC X(398).
       01  CLI-CAT-HEADER.
           05  CH-SORT-GROUP            PIC X(1).
           05  CH-REC-TYPE              PIC X(1).
           05  CH-FIRM-ID               PIC X(8).
           05  CH-FILE-TYPE             PIC X(8).
           05  CH-BUS-DATE              PIC 9(8).
           05  CH-RUN-ID                PIC X(16).
           05  CH-VERSION               PIC X(4).
           05  FILLER                   PIC X(354).
       01  CLI-CAT-CUSTOMER.
           05  CU-SORT-GROUP            PIC X(1).
           05  CU-REC-TYPE              PIC X(1).
           05  CU-CUSTOMER-ID           PIC X(10).
           05  CU-CUSTOMER-TYPE         PIC X(1).
           05  CU-CLIENT-TYPE           PIC X(4).
           05  CU-LAST-NAME             PIC X(30).
           05  CU-FIRST-NAME            PIC X(30).
           05  CU-DOB-OR-FORMATION      PIC 9(8).
           05  CU-YEAR-OF-BIRTH         PIC 9(4).
           05  CU-TIN-TYPE              PIC X(4).
           05  CU-TIN-HASH              PIC X(16).
           05  CU-CITIZENSHIP           PIC X(2).
           05  CU-RESIDENCE             PIC X(2).
           05  CU-ADDR-LINE1            PIC X(40).
           05  CU-ADDR-CITY             PIC X(20).
           05  CU-ADDR-STATE            PIC X(2).
           05  CU-ADDR-ZIP              PIC X(10).
           05  CU-CLIENT-STATUS         PIC X(8).
           05  CU-CIP-STATUS            PIC X(4).
           05  CU-FDID-COUNT            PIC 9(4).
           05  CU-ACTION                PIC X(1).
           05  CU-UPDATE-FLAG           PIC X(1).
           05  CU-CREATED-DATE          PIC 9(8).
           05  CU-LAST-MAINT-DATE       PIC 9(8).
           05  FILLER                   PIC X(181).
       01  CLI-CAT-FDID.
           05  CF-SORT-GROUP            PIC X(1).
           05  CF-REC-TYPE              PIC X(1).
           05  CF-CUSTOMER-ID           PIC X(10).
           05  CF-FDID                  PIC X(10).
           05  CF-FDID-TYPE             PIC X(2).
           05  CF-REGISTRATION          PIC X(6).
           05  CF-ACCT-TYPE             PIC X(2).
           05  CF-ACCT-STATUS           PIC X(8).
           05  CF-OPEN-DATE             PIC 9(8).
           05  CF-STATUS-DATE           PIC 9(8).
           05  CF-BRANCH                PIC X(6).
           05  CF-ROLE                  PIC X(4).
           05  FILLER                   PIC X(334).
       01  CLI-CAT-TRAILER.
           05  CZ-SORT-GROUP            PIC X(1).
           05  CZ-REC-TYPE              PIC X(1).
           05  CZ-FIRM-ID               PIC X(8).
           05  CZ-BUS-DATE              PIC 9(8).
           05  CZ-CUSTOMER-CNT          PIC 9(8).
           05  CZ-FDID-CNT              PIC 9(8).
           05  CZ-TOTAL-CNT             PIC 9(8).
           05  CZ-REJECT-CNT            PIC 9(8).
           05  FILLER                   PIC X(350).
