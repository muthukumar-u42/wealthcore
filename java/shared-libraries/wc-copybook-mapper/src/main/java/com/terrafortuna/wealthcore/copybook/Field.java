/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.copybook;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** One copybook item with its computed offset and length (per occurrence). */
public final class Field {
    public enum Kind { GROUP, ALPHA, ZONED, PACKED, BINARY, SIGN_SEPARATE }

    private static final Pattern REPEAT = Pattern.compile("([X9AVS])\\((\\d+)\\)");

    final int level;
    final String name;
    final List<Field> children = new ArrayList<>();
    Kind kind = Kind.GROUP;
    int digits;      // total numeric digits
    int scale;       // digits after V
    boolean signed;
    int occurs = 1;
    String redefines;
    int offset;
    int size;        // bytes for one occurrence

    Field(int level, String name) {
        this.level = level;
        this.name = name;
    }

    void setPicture(String pic, String clause) {
        String p = pic.toUpperCase();
        Matcher m = REPEAT.matcher(p);
        StringBuilder sb = new StringBuilder();
        int last = 0;
        while (m.find()) {
            sb.append(p, last, m.start()).append(String.valueOf(m.group(1)).repeat(Integer.parseInt(m.group(2))));
            last = m.end();
        }
        sb.append(p.substring(last));
        String exp = sb.toString();
        signed = exp.startsWith("S");
        if (exp.contains("X") || exp.contains("A")) {
            kind = Kind.ALPHA;
            size = exp.length();
            return;
        }
        String num = exp.replace("S", "");
        int v = num.indexOf('V');
        digits = num.replace("V", "").length();
        scale = v < 0 ? 0 : num.length() - v - 1;
        if (clause.contains("COMP-3") || clause.contains("PACKED-DECIMAL")) {
            kind = Kind.PACKED;
            size = digits / 2 + 1;
        } else if (clause.matches(".*\\bCOMP(-5|-4)?\\b.*") || clause.contains("BINARY")) {
            kind = Kind.BINARY;
            size = digits <= 4 ? 2 : digits <= 9 ? 4 : 8;
        } else if (clause.contains("SIGN LEADING SEPARATE") || clause.contains("SIGN IS LEADING SEPARATE")) {
            kind = Kind.SIGN_SEPARATE;
            size = digits + 1;
        } else {
            kind = Kind.ZONED;
            size = digits;
        }
    }

    /** Assign offsets; returns the bytes this item occupies including OCCURS. */
    int layout(int start) {
        offset = start;
        if (kind == Kind.GROUP) {
            int pos = start;
            int max = 0;
            java.util.Map<String, Field> byName = new java.util.HashMap<>();
            for (Field c : children) {
                if (c.redefines != null && byName.containsKey(c.redefines)) {
                    Field base = byName.get(c.redefines);
                    c.layout(base.offset);
                } else {
                    pos += c.layout(pos);
                }
                byName.put(c.name, c);
                max = Math.max(max, pos - start);
            }
            size = max;
        }
        return size * occurs;
    }

    public String name() {
        return name;
    }

    public Kind kind() {
        return kind;
    }

    public int offset() {
        return offset;
    }

    public int size() {
        return size;
    }

    public int occurs() {
        return occurs;
    }

    public int scale() {
        return scale;
    }

    public boolean signed() {
        return signed;
    }

    public List<Field> children() {
        return children;
    }

    public int length() {
        return size * occurs;
    }
}
