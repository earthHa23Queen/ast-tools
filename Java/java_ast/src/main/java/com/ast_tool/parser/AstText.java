package com.ast_tool.parser;

import com.github.javaparser.ast.Node;
import com.github.javaparser.ast.comments.Comment;

import java.util.ArrayList;
import java.util.List;

/**
 * AstText
 * ASTノードのテキスト化を一本化するユーティリティ。
 *
 * JavaParserの既定の出力（Node#toString）は、そのノードに紐づくコメントも一緒に出力する。
 * CSVの1セルにコメントが混入すると、後段（Cleaner）の分割・トリミングの前提が壊れるため、
 * ここでコメントを除いたテキストを生成する。
 *
 * 適用箇所：
 * ・import宣言（importListの区切り文字 " / " がコメント内に現れることを防ぐ）
 * ・制御構造の条件式・caseのラベル・catchの引数（processContent）
 * ・引数の宣言テキスト（arg列）
 * ・アノテーションの生テキスト（rawAnnotations）
 * ・定数の初期化式（定数行）
 *
 * 実装方針：元のASTを破壊しないよう、必ずclone()してからコメントを除去する。
 */
public final class AstText {

    private AstText() {
    }

    /**
     * コメントを除いたテキストを返す。
     *
     * @param node 対象ノード（nullの場合は空文字を返す）
     * @return コメントを含まない整形済みテキスト
     */
    public static String print(Node node) {
        if (node == null) {
            return "";
        }

        Node copy = node.clone();

        // 自身に紐づくコメント（行コメント・ブロックコメント・Javadoc）
        copy.removeComment();

        // 子孫に紐づくコメント
        for (Comment comment : new ArrayList<>(copy.getAllContainedComments())) {
            comment.remove();
        }

        // どのノードにも属さないコメント（孤立コメント）
        List<Comment> orphans = new ArrayList<>(copy.getOrphanComments());
        for (Comment comment : orphans) {
            copy.removeOrphanComment(comment);
        }

        return copy.toString();
    }

    /**
     * コメントを除いたテキストを、前後の空白を除いて返す。
     */
    public static String printTrimmed(Node node) {
        return print(node).trim();
    }
}
