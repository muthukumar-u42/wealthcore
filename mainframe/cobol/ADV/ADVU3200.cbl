      *================================================================*
      * ADVU3200 - PAYOUT GRID TIER CROSSING WITHIN THE MONTH          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLED BY ADVR7200 (JADVPAYC). THE MONTH'S LEGS WERE ACCRUED AT*
      * THE GRID RATE FOR T12 AT THE START OF THE MONTH (ADV-BR-021).  *
      * IF T12 + MONTH PRODUCTION CROSSES ONE OR MORE FLOORS, ONLY THE *
      * PRODUCTION ABOVE EACH FLOOR EARNS THE RATE STEP (INCREMENTAL,  *
      * NON-RETROACTIVE - ADV-BR-022). GS-51: 492,000 + 20,000 CROSSES *
      * 500,000 -> 12,000 X (0.40 - 0.35) = 600.00 UPLIFT.             *
      * RULES : ADV-BR-020, ADV-BR-021, ADV-BR-022                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVU3200.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-END                       PIC S9(11)V99   COMP-3.
       01  WS-RAW                       PIC S9(11)V9(6) COMP-3.
       LINKAGE SECTION.
       COPY ADVCTLNK.
       COPY ADVCGRID.
       PROCEDURE DIVISION USING ADV-TIER-LINK ADV-GRID-REC.
       0000-MAIN.
           MOVE '00' TO AT-RESULT
           MOVE 0 TO AT-UPLIFT AT-CROSS-CNT WS-RAW
           IF GR-TIER-CNT = 0
               MOVE 0 TO AT-RATE-START AT-RATE-END
               MOVE '90' TO AT-RESULT
               GOBACK
           END-IF
           MOVE GR-TIER-RATE(1) TO AT-RATE-START
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > GR-TIER-CNT
               IF AT-T12-START >= GR-TIER-FLOOR(WS-I)
                   MOVE GR-TIER-RATE(WS-I) TO AT-RATE-START
               END-IF
           END-PERFORM
           MOVE AT-RATE-START TO AT-RATE-END
           IF AT-MONTH-PROD <= 0
               GOBACK
           END-IF
           COMPUTE WS-END = AT-T12-START + AT-MONTH-PROD
      *> RULE ADV-BR-022 EACH FLOOR CROSSED IN THE MONTH: THE PART OF
      *> THE MONTH ABOVE THE FLOOR EARNS (THIS RATE - PREVIOUS RATE)
           PERFORM VARYING WS-I FROM 2 BY 1 UNTIL WS-I > GR-TIER-CNT
               IF AT-T12-START < GR-TIER-FLOOR(WS-I) AND
                  WS-END > GR-TIER-FLOOR(WS-I)
                   COMPUTE WS-RAW = WS-RAW +
                       (WS-END - GR-TIER-FLOOR(WS-I)) *
                       (GR-TIER-RATE(WS-I) - GR-TIER-RATE(WS-I - 1))
                   ADD 1 TO AT-CROSS-CNT
                   MOVE GR-TIER-RATE(WS-I) TO AT-RATE-END
               END-IF
           END-PERFORM
           COMPUTE AT-UPLIFT ROUNDED = WS-RAW
           GOBACK.
