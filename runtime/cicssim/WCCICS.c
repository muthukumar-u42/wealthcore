/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
 * WCCICS - wc-cicssim command entry. Translated programs CALL 'WCCICS' USING
 * WCCICS-BLOCK DFHEIBLK <area>; libcob resolves bin/WCCICS.so. The driver
 * (cicssim.py) loads the same shared object first and registers its handler,
 * so every EXEC CICS command lands in the driver with pointers to the
 * caller's storage. Without a driver (batch misuse) the call fails RC 16. */
typedef int (*wccics_cb)(unsigned char *, unsigned char *, unsigned char *);
static wccics_cb handler = 0;
void wccics_register(wccics_cb cb) { handler = cb; }
int WCCICS(unsigned char *blk, unsigned char *eib, unsigned char *area)
{
    return handler ? handler(blk, eib, area) : 16;
}
