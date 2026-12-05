/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.copybook;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Parsed COBOL copybook: the subset the WealthCore inventory uses - levels 01-49, PIC X / 9 / S9 / V,
 * USAGE COMP-3 / COMP / COMP-5 / DISPLAY, SIGN LEADING SEPARATE, OCCURS n TIMES (fixed), FILLER and
 * level-88 condition names (ignored for layout). REDEFINES is honoured as an alternative view
 * (the redefining item reuses the offset of the item it redefines).
 *
 * <p>Same rules as runtime/wcrt/copybook.py so Java and the runtime cannot drift (SRS 03 §6).
 */
public final class Copybook {
    private static final Pattern ITEM = Pattern.compile(
            "^\\s*(\\d{2})\\s+([A-Z0-9-]+)(.*)$");
    private static final Pattern PIC = Pattern.compile("PIC(?:TURE)?\\s+(\\S+)");
    private static final Pattern OCCURS = Pattern.compile("OCCURS\\s+(\\d+)(?:\\s+TIMES)?");
    private static final Pattern REDEFINES = Pattern.compile("REDEFINES\\s+([A-Z0-9-]+)");

    private final Field root;

    private Copybook(Field root) {
        this.root = root;
    }

    public Field root() {
        return root;
    }

    public int length() {
        return root.length();
    }

    public static Copybook load(Path p) throws IOException {
        return parse(Files.readAllLines(p));
    }

    public static Copybook parse(List<String> lines) {
        StringBuilder text = new StringBuilder();
        for (String raw : lines) {
            if (raw.length() > 6 && (raw.charAt(6) == '*' || raw.charAt(6) == '/')) {
                continue;
            }
            String area = raw.length() > 72 ? raw.substring(0, 72) : raw;
            area = area.length() > 7 ? area.substring(7) : "";
            text.append(' ').append(area);
        }
        List<Field> stack = new ArrayList<>();
        Field root = null;
        for (String stmt : text.toString().split("\\.(\\s|$)")) {
            Matcher m = ITEM.matcher(stmt.trim().replaceAll("\\s+", " "));
            if (!m.find()) {
                continue;
            }
            int level = Integer.parseInt(m.group(1));
            if (level == 88 || level == 66) {
                continue;
            }
            String name = m.group(2);
            String rest = m.group(3).toUpperCase();
            Field f = new Field(level, name);
            Matcher pm = PIC.matcher(rest);
            if (pm.find()) {
                f.setPicture(pm.group(1), rest);
            }
            Matcher om = OCCURS.matcher(rest);
            if (om.find()) {
                f.occurs = Integer.parseInt(om.group(1));
            }
            Matcher rm = REDEFINES.matcher(rest);
            if (rm.find()) {
                f.redefines = rm.group(1);
            }
            while (!stack.isEmpty() && stack.get(stack.size() - 1).level >= level) {
                stack.remove(stack.size() - 1);
            }
            if (stack.isEmpty()) {
                if (root != null) {
                    break; // first 01 only
                }
                root = f;
            } else {
                stack.get(stack.size() - 1).children.add(f);
            }
            stack.add(f);
        }
        if (root == null) {
            throw new IllegalArgumentException("no 01 level found");
        }
        root.layout(0);
        return new Copybook(root);
    }
}
