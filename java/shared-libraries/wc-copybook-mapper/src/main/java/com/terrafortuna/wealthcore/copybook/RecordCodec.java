/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.copybook;

import java.math.BigDecimal;
import java.math.BigInteger;
import java.nio.charset.Charset;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Decode / encode a fixed-length record with a {@link Copybook}. Groups become nested maps, OCCURS
 * become lists, numerics become BigDecimal with the picture scale, FILLER is skipped on decode and
 * preserved byte for byte on encode (encode starts from the original image when one is given).
 * Charset: ASCII/ISO-8859-1 locally; Cp037 for EBCDIC images from z/OS.
 */
public final class RecordCodec {
    private final Copybook cb;
    private final Charset cs;

    public RecordCodec(Copybook cb) {
        this(cb, StandardCharsets.ISO_8859_1);
    }

    public RecordCodec(Copybook cb, Charset cs) {
        this.cb = cb;
        this.cs = cs;
    }

    public Map<String, Object> decode(byte[] rec) {
        @SuppressWarnings("unchecked")
        Map<String, Object> m = (Map<String, Object>) decodeField(cb.root(), rec, 0);
        return m;
    }

    private Object decodeField(Field f, byte[] rec, int base) {
        if (f.occurs > 1) {
            List<Object> out = new ArrayList<>(f.occurs);
            for (int i = 0; i < f.occurs; i++) {
                out.add(decodeOne(f, rec, base + i * f.size));
            }
            return out;
        }
        return decodeOne(f, rec, base);
    }

    private Object decodeOne(Field f, byte[] rec, int at) {
        if (f.kind == Field.Kind.GROUP) {
            Map<String, Object> m = new LinkedHashMap<>();
            for (Field c : f.children) {
                if (!c.name.equals("FILLER")) {
                    m.put(c.name, decodeField(c, rec, at + (c.offset - f.offset)));
                }
            }
            return m;
        }
        return decodeElementary(f, rec, at);
    }

    private Object decodeElementary(Field f, byte[] rec, int at) {
        switch (f.kind) {
            case ALPHA:
                return new String(rec, at, f.size, cs);
            case PACKED: {
                StringBuilder d = new StringBuilder();
                for (int i = 0; i < f.size; i++) {
                    int b = rec[at + i] & 0xFF;
                    d.append((char) ('0' + (b >> 4)));
                    if (i < f.size - 1) {
                        d.append((char) ('0' + (b & 0x0F)));
                    }
                }
                int signNib = rec[at + f.size - 1] & 0x0F;
                BigInteger v = new BigInteger(d.toString());
                if (signNib == 0x0D || signNib == 0x0B) {
                    v = v.negate();
                }
                return new BigDecimal(v, f.scale);
            }
            case BINARY: {
                BigInteger v = new BigInteger(java.util.Arrays.copyOfRange(rec, at, at + f.size));
                return new BigDecimal(v, f.scale);
            }
            case SIGN_SEPARATE: {
                String s = new String(rec, at, f.size, cs);
                BigInteger v = new BigInteger(s.substring(1).trim().isEmpty() ? "0" : s.substring(1));
                return new BigDecimal(s.charAt(0) == '-' ? v.negate() : v, f.scale);
            }
            case ZONED: {
                byte[] z = java.util.Arrays.copyOfRange(rec, at, at + f.size);
                boolean neg = false;
                if (f.signed) {
                    int last = z[z.length - 1] & 0xFF;
                    // ASCII overpunch (GnuCOBOL): 0x70-0x79 negative ('p'..'y'), '0'-'9' positive
                    if (last >= 0x70 && last <= 0x79) {
                        neg = true;
                        z[z.length - 1] = (byte) (last - 0x40);
                    }
                }
                String s = new String(z, cs).replace(' ', '0');
                BigInteger v = new BigInteger(s);
                return new BigDecimal(neg ? v.negate() : v, f.scale);
            }
            default:
                throw new IllegalStateException(f.kind.toString());
        }
    }

    /** Encode values onto a copy of {@code image} (or blanks) - fields absent from the map are kept. */
    public byte[] encode(Map<String, Object> values, byte[] image) {
        byte[] out = image != null ? image.clone() : blank();
        encodeField(cb.root(), values, out, 0);
        return out;
    }

    private byte[] blank() {
        byte[] b = new byte[cb.length()];
        java.util.Arrays.fill(b, (byte) ' ');
        return b;
    }

    @SuppressWarnings("unchecked")
    private void encodeField(Field f, Object v, byte[] out, int base) {
        if (v == null) {
            return;
        }
        if (f.occurs > 1) {
            List<Object> l = (List<Object>) v;
            for (int i = 0; i < Math.min(l.size(), f.occurs); i++) {
                encodeOne(f, l.get(i), out, base + i * f.size);
            }
            return;
        }
        encodeOne(f, v, out, base);
    }

    @SuppressWarnings("unchecked")
    private void encodeOne(Field f, Object v, byte[] out, int at) {
        if (f.kind == Field.Kind.GROUP) {
            Map<String, Object> m = (Map<String, Object>) v;
            for (Field c : f.children) {
                if (m.containsKey(c.name)) {
                    encodeField(c, m.get(c.name), out, at + (c.offset - f.offset));
                }
            }
            return;
        }
        byte[] b = encodeElementary(f, v);
        System.arraycopy(b, 0, out, at, f.size);
    }

    private byte[] encodeElementary(Field f, Object v) {
        if (f.kind == Field.Kind.ALPHA) {
            String s = String.valueOf(v);
            byte[] b = new byte[f.size];
            java.util.Arrays.fill(b, (byte) ' ');
            byte[] src = s.getBytes(cs);
            System.arraycopy(src, 0, b, 0, Math.min(src.length, f.size));
            return b;
        }
        BigDecimal d = (v instanceof BigDecimal bd) ? bd : new BigDecimal(String.valueOf(v));
        BigInteger u = d.setScale(f.scale, java.math.RoundingMode.HALF_UP).unscaledValue();
        boolean neg = u.signum() < 0;
        String digits = u.abs().toString();
        switch (f.kind) {
            case PACKED: {
                String padded = "0".repeat(Math.max(0, f.size * 2 - 1 - digits.length())) + digits;
                padded = padded.substring(padded.length() - (f.size * 2 - 1));
                byte[] b = new byte[f.size];
                for (int i = 0; i < f.size; i++) {
                    int hi = padded.charAt(i * 2) - '0';
                    int lo = i < f.size - 1 ? padded.charAt(i * 2 + 1) - '0' : (neg ? 0x0D : (f.signed ? 0x0C : 0x0F));
                    b[i] = (byte) ((hi << 4) | lo);
                }
                return b;
            }
            case BINARY: {
                byte[] raw = u.toByteArray();
                byte[] b = new byte[f.size];
                byte fill = (byte) (neg ? 0xFF : 0x00);
                java.util.Arrays.fill(b, fill);
                System.arraycopy(raw, Math.max(0, raw.length - f.size), b,
                        Math.max(0, f.size - raw.length), Math.min(raw.length, f.size));
                return b;
            }
            case SIGN_SEPARATE: {
                String s = (neg ? "-" : "+") + "0".repeat(Math.max(0, f.digits - digits.length())) + digits;
                return s.getBytes(cs);
            }
            case ZONED: {
                String s = "0".repeat(Math.max(0, f.digits - digits.length())) + digits;
                byte[] b = s.getBytes(cs);
                if (neg && f.signed) {
                    b[b.length - 1] = (byte) (b[b.length - 1] + 0x40);
                }
                return b;
            }
            default:
                throw new IllegalStateException(f.kind.toString());
        }
    }
}
