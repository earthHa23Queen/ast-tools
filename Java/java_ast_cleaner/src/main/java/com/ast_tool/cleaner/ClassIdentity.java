package com.ast_tool.cleaner;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * ClassIdentity
 * 同じファイルに同名のクラスが複数ある場合に限り、className を「外側.内側」の形に書き換える。
 *
 * 背景
 *   AST の className は単純名で、外側のクラスを含まない。同じファイルの中で、
 *   別々の外側のクラスがそれぞれ同名のネストクラス（例: 3 つの Builder）を持つと、
 *   キー（filePath#className#process1…）が衝突し、
 *   型の索引（TypeIndex）が 1 つに統合され、SQLite の結合で行が倍になっていた。
 *
 * 方針（AST の CSV は変更しない）
 *   ・書き換えは、同名のクラスが 2 つ以上あるファイルの、そのクラスだけ。
 *     名前が衝突していないクラスの className・targetId は変わらない。
 *   ・書式は「直近の外側の名前.単純名」（例: ReadWriteLockVisitor.Builder）。
 *     外側の名前も衝突していて修飾されていれば、その修飾済みの名前を使う。
 *   ・修飾しても重複する場合（別々のメソッドの中の同名のローカルクラスなど）は、
 *     2 つ目以降に $2、$3 を付ける。
 *   ・型情報行の outer スロットも、外側の書き換え後の名前にする。
 *
 * 区別の根拠（AST の書き出し順）
 *   AST は 1 クラスずつ、そのクラスの行を続けて書く。
 *   ・method: 型情報行（processContent="type"）がクラスのブロックの最後になる。
 *     型情報行は 20 件ごとにページ分割される（process3 = 0, 1, …）。
 *   ・source: ハイフン行の後に、クラス行が method と同じ順で並ぶ。
 *   ・field : フィールド行（fieldKind="field"）の数は、クラス行の
 *             variableCount + constantCount に一致する。
 *   ブロックの順は、クラス（先行順）→ enum → record。
 *   外側の型は、同じファイル内の、その名前のブロックから特定する
 *   （Java は、入れ子の型に外側と同名を付けられないため、一意に決まる）。
 *
 * 整列できない場合（想定外の並び）は、そのファイルを書き換えず、標準エラーに理由を出す。
 */
public final class ClassIdentity {

    private ClassIdentity() {
    }

    /** 1 クラス分のブロック */
    private static final class Block {
        final String name;
        String outerName = CsvUtil.HYPHEN;
        final List<Integer> methodRowIdx = new ArrayList<>();
        final List<Integer> typeRowIdx = new ArrayList<>();
        boolean sawType;
        int lastPage;
        int sourceRowIdx = -1;
        final List<Integer> fieldRowIdx = new ArrayList<>();
        String base;
        boolean baseResolving;
        String display;

        Block(String name) {
            this.name = name;
        }
    }

    public static void qualify(
            List<Map<String, String>> sourceRows,
            List<Map<String, String>> methodRows,
            List<Map<String, String>> fieldRows) {

        Map<String, List<Integer>> methodByFile = new LinkedHashMap<>();
        for (int i = 0; i < methodRows.size(); i++) {
            Map<String, String> row = methodRows.get(i);
            if (RowKind.of(row) == RowKind.EMPTY_FILE) {
                continue;
            }
            String className = CsvUtil.get(row, "className", CsvUtil.HYPHEN);
            if (CsvUtil.HYPHEN.equals(className)) {
                continue;
            }
            methodByFile.computeIfAbsent(CsvUtil.get(row, "filePath", ""), k -> new ArrayList<>()).add(i);
        }

        Map<String, List<Integer>> sourceByFile = new HashMap<>();
        for (int i = 0; i < sourceRows.size(); i++) {
            Map<String, String> row = sourceRows.get(i);
            if (CsvUtil.HYPHEN.equals(CsvUtil.get(row, "className", CsvUtil.HYPHEN))) {
                continue; // ファイル行
            }
            sourceByFile.computeIfAbsent(TypeIndex.filePathOf(row), k -> new ArrayList<>()).add(i);
        }

        Map<String, List<Integer>> fieldByFile = new HashMap<>();
        for (int i = 0; i < fieldRows.size(); i++) {
            Map<String, String> row = fieldRows.get(i);
            if (!"field".equals(CsvUtil.get(row, "fieldKind", ""))) {
                continue;
            }
            fieldByFile.computeIfAbsent(CsvUtil.get(row, "filePath", ""), k -> new ArrayList<>()).add(i);
        }

        int changedFiles = 0;
        for (Map.Entry<String, List<Integer>> entry : methodByFile.entrySet()) {
            String file = entry.getKey();
            List<Block> blocks = segment(methodRows, entry.getValue());
            if (!hasDuplicateName(blocks)) {
                continue;
            }
            String problem = align(blocks, sourceRows, sourceByFile.get(file), fieldRows, fieldByFile.get(file));
            if (problem != null) {
                System.err.println("[ClassIdentity] 同名クラスを修飾しません: " + file + "（" + problem + "）");
                continue;
            }
            assignDisplayNames(blocks);
            apply(blocks, sourceRows, methodRows, fieldRows);
            changedFiles++;
        }
        if (changedFiles > 0) {
            System.err.println("[ClassIdentity] 同名クラスを修飾したファイル数: " + changedFiles);
        }
    }

    // ===================================================================
    // ブロックの切り分け（method）
    // ===================================================================

    private static List<Block> segment(List<Map<String, String>> methodRows, List<Integer> indexes) {
        List<Block> blocks = new ArrayList<>();
        Block current = null;

        for (int idx : indexes) {
            Map<String, String> row = methodRows.get(idx);
            RowKind kind = RowKind.of(row);
            String name = CsvUtil.get(row, "className", CsvUtil.HYPHEN);
            int page = CsvUtil.getInt(row, "process3", 0);

            boolean startsNewBlock;
            if (current == null || !current.name.equals(name)) {
                startsNewBlock = true;
            } else if (current.sawType) {
                // 型情報行の後は、同じ型情報行のページの続きでなければ、次のクラスの始まり
                startsNewBlock = !(kind == RowKind.TYPE && page == current.lastPage + 1);
            } else {
                startsNewBlock = false;
            }

            if (startsNewBlock) {
                current = new Block(name);
                blocks.add(current);
            }

            current.methodRowIdx.add(idx);
            if (kind == RowKind.TYPE) {
                current.sawType = true;
                current.lastPage = page;
                current.typeRowIdx.add(idx);
                for (String slot : TypeIndex.slotsOf(row)) {
                    if (slot.startsWith("outer ")) {
                        current.outerName = slot.substring("outer ".length()).trim();
                    }
                }
            }
        }
        return blocks;
    }

    private static boolean hasDuplicateName(List<Block> blocks) {
        Set<String> seen = new HashSet<>();
        for (Block b : blocks) {
            if (!seen.add(b.name)) {
                return true;
            }
        }
        return false;
    }

    // ===================================================================
    // source / field のブロックへの割り当て
    // ===================================================================

    /** 割り当てられなければ、理由を返す。成功なら null。 */
    private static String align(
            List<Block> blocks,
            List<Map<String, String>> sourceRows, List<Integer> sourceIdx,
            List<Map<String, String>> fieldRows, List<Integer> fieldIdx) {

        List<Integer> src = sourceIdx == null ? List.of() : sourceIdx;
        if (src.size() != blocks.size()) {
            return "クラス行の数（" + src.size() + "）と型の数（" + blocks.size() + "）が一致しない";
        }
        for (int k = 0; k < blocks.size(); k++) {
            String srcName = CsvUtil.get(sourceRows.get(src.get(k)), "className", CsvUtil.HYPHEN);
            if (!srcName.equals(blocks.get(k).name)) {
                return "クラス行の並びが一致しない: " + srcName + " / " + blocks.get(k).name;
            }
            blocks.get(k).sourceRowIdx = src.get(k);
        }

        List<Integer> fld = fieldIdx == null ? List.of() : fieldIdx;
        int pos = 0;
        for (Block block : blocks) {
            Map<String, String> srcRow = sourceRows.get(block.sourceRowIdx);
            int count = CsvUtil.getInt(srcRow, "variableCount", 0) + CsvUtil.getInt(srcRow, "constantCount", 0);
            for (int j = 0; j < count; j++) {
                if (pos >= fld.size()) {
                    return "フィールド行が不足している: " + block.name;
                }
                Map<String, String> fieldRow = fieldRows.get(fld.get(pos));
                if (!block.name.equals(CsvUtil.get(fieldRow, "className", CsvUtil.HYPHEN))) {
                    return "フィールド行の className が一致しない: " + block.name;
                }
                block.fieldRowIdx.add(fld.get(pos));
                pos++;
            }
        }
        if (pos != fld.size()) {
            return "フィールド行が余っている（" + (fld.size() - pos) + " 行）";
        }
        return null;
    }

    // ===================================================================
    // 修飾名の決定
    // ===================================================================

    private static void assignDisplayNames(List<Block> blocks) {
        Map<String, Integer> nameCount = new HashMap<>();
        for (Block b : blocks) {
            nameCount.merge(b.name, 1, Integer::sum);
        }
        for (int i = 0; i < blocks.size(); i++) {
            resolveBase(blocks, i, nameCount);
        }

        Map<String, Integer> seen = new HashMap<>();
        for (Block b : blocks) {
            int order = seen.merge(b.base, 1, Integer::sum);
            b.display = order == 1 ? b.base : b.base + "$" + order;
        }
    }

    private static String resolveBase(List<Block> blocks, int i, Map<String, Integer> nameCount) {
        Block b = blocks.get(i);
        if (b.base != null) {
            return b.base;
        }
        if (nameCount.get(b.name) == 1 || b.baseResolving) {
            b.base = b.name;
            return b.base;
        }
        b.baseResolving = true;
        int outer = findOuter(blocks, i);
        b.base = outer < 0 ? b.name : resolveBase(blocks, outer, nameCount) + "." + b.name;
        b.baseResolving = false;
        return b.base;
    }

    /**
     * 直近の外側のブロックの位置。無ければ -1。
     * 同名の候補が複数あるときは、直前にある最も近いものを取る
     * （外側のクラスは先に書かれる。enum / record の中の型だけは、外側が後ろになるため、
     * 直前に無ければ、直後の最も近いものを取る）。
     */
    private static int findOuter(List<Block> blocks, int i) {
        String outerName = blocks.get(i).outerName;
        if (outerName == null || CsvUtil.HYPHEN.equals(outerName) || outerName.isBlank()) {
            return -1;
        }
        for (int j = i - 1; j >= 0; j--) {
            if (blocks.get(j).name.equals(outerName)) {
                return j;
            }
        }
        for (int j = i + 1; j < blocks.size(); j++) {
            if (blocks.get(j).name.equals(outerName)) {
                return j;
            }
        }
        return -1;
    }

    // ===================================================================
    // 書き換え
    // ===================================================================

    private static void apply(
            List<Block> blocks,
            List<Map<String, String>> sourceRows,
            List<Map<String, String>> methodRows,
            List<Map<String, String>> fieldRows) {

        for (int i = 0; i < blocks.size(); i++) {
            Block b = blocks.get(i);
            int outerIndex = findOuter(blocks, i);
            String outerDisplay = outerIndex < 0 ? null : blocks.get(outerIndex).display;

            for (int idx : b.methodRowIdx) {
                methodRows.get(idx).put("className", b.display);
            }
            if (outerDisplay != null) {
                for (int idx : b.typeRowIdx) {
                    rewriteOuterSlot(methodRows.get(idx), outerDisplay);
                }
            }
            sourceRows.get(b.sourceRowIdx).put("className", b.display);
            for (int idx : b.fieldRowIdx) {
                fieldRows.get(idx).put("className", b.display);
            }
        }
    }

    /** 型情報行の "outer X" を "outer <外側の書き換え後の名前>" にする */
    private static void rewriteOuterSlot(Map<String, String> typeRow, String outerDisplay) {
        for (int c = 1; c <= 20; c++) {
            String key = "arg" + c;
            String value = typeRow.get(key);
            if (value != null && value.startsWith("outer ")) {
                typeRow.put(key, "outer " + outerDisplay);
            }
        }
    }
}
