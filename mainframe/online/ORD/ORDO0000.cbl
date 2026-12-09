      *================================================================*
      * ORDO0000 - ORDER ENTRY MENU (TRANSACTION OE00, MAP ORDM00A)    *
      * PSEUDO-CONVERSATIONAL: FIRST ENTRY (EIBCALEN = 0) OR ENTRY BY  *
      * XCTL FROM ANOTHER ORD SCREEN SENDS A FRESH MENU; RE-ENTRY BY   *
      * OE00 RECEIVES THE SELECTION AND XCTLS TO THE SCREEN PROGRAM    *
      * WITH ORDCOMM CONTEXT (ACCOUNT / ORDER ID). PF3 OR CLEAR ENDS   *
      * THE CONVERSATION. AN UNINSTALLED TARGET (PGMIDERR) IS REPORTED *
      * ON THE MENU, NOT ABENDED.                                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDO0000.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ORDCOMM.
       COPY ORDM0000.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TARGET                    PIC X(8).
       01  WS-END-MSG                   PIC X(40)
               VALUE 'ORDER ENTRY SESSION ENDED'.
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           IF EIBCALEN = 0
               INITIALIZE ORD-COMMAREA
               SET OC-VALID TO TRUE
               PERFORM 1000-SEND-FRESH
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO ORD-COMMAREA
               IF NOT OC-VALID
                   EXEC CICS ABEND ABCODE('OCA1') END-EXEC
               END-IF
               IF OC-FROM-PGM NOT = 'ORDO0000'
                   PERFORM 1000-SEND-FRESH
               ELSE
                   PERFORM 2000-PROCESS-KEY
               END-IF
           END-IF
           MOVE 'ORDO0000' TO OC-FROM-PGM
           EXEC CICS RETURN TRANSID('OE00')
                COMMAREA(ORD-COMMAREA) LENGTH(LENGTH OF ORD-COMMAREA)
           END-EXEC.

       1000-SEND-FRESH.
           MOVE LOW-VALUES TO ORDM00AO
           MOVE WS-USERID TO USERIDO
           MOVE OC-ACCOUNT TO ACCTO
           MOVE OC-ORDER-ID TO ORDIDO
           MOVE OC-MSG TO MSGO
           MOVE SPACES TO OC-MSG
           EXEC CICS SEND MAP('ORDM00A') MAPSET('ORDM0000') ERASE
           END-EXEC.

       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
             WHEN DFHCLEAR
               EXEC CICS SEND TEXT FROM(WS-END-MSG) ERASE END-EXEC
               EXEC CICS RETURN END-EXEC
             WHEN DFHENTER
               PERFORM 3000-SELECT
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER=SELECT  PF3=EXIT' TO OC-MSG
               PERFORM 1000-SEND-FRESH
           END-EVALUATE.

       3000-SELECT.
           EXEC CICS RECEIVE MAP('ORDM00A') MAPSET('ORDM0000')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               MOVE 'ENTER A SELECTION (1-5)' TO OC-MSG
               PERFORM 1000-SEND-FRESH
               EXIT PARAGRAPH
           END-IF
           IF ACCTL > 0
               MOVE FUNCTION UPPER-CASE(ACCTI) TO OC-ACCOUNT
           END-IF
           IF ORDIDL > 0
               MOVE FUNCTION UPPER-CASE(ORDIDI) TO OC-ORDER-ID
           END-IF
           EVALUATE OPTIONI
             WHEN '1' MOVE 'ORDO0100' TO WS-TARGET
             WHEN '2' MOVE 'ORDO0400' TO WS-TARGET
             WHEN '3' MOVE 'ORDO0200' TO WS-TARGET
                      IF OC-ORDER-ID = SPACES
                          MOVE 'OPTION 3 NEEDS AN ORDER ID' TO OC-MSG
                          PERFORM 1000-SEND-FRESH
                          EXIT PARAGRAPH
                      END-IF
             WHEN '4' MOVE 'ORDO0600' TO WS-TARGET
             WHEN '5' MOVE 'ORDO0500' TO WS-TARGET
             WHEN OTHER
               MOVE 'SELECTION MUST BE 1-5' TO OC-MSG
               PERFORM 1000-SEND-FRESH
               EXIT PARAGRAPH
           END-EVALUATE
           MOVE 'ORDO0000' TO OC-FROM-PGM OC-RETURN-PGM
           MOVE SPACES TO OC-STATE
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(ORD-COMMAREA) LENGTH(LENGTH OF ORD-COMMAREA)
                RESP(WS-RESP) END-EXEC
           STRING 'PROGRAM ' WS-TARGET ' IS NOT INSTALLED'
                  DELIMITED BY SIZE INTO OC-MSG
           PERFORM 1000-SEND-FRESH.
