import Foundation

/// Starter kit for building your own toy programming language ("NuLang", ".nul").
///
/// The four constants below are written verbatim into a new project folder by
/// `WorkspaceManager.createLanguageKitProject(named:)` and by the
/// `ProjectStarterKind.languageKit` scaffold template. `interpreterPython` is a
/// complete, runnable pure-Python interpreter for the exact syntax that
/// `languageJSON` describes and `helloProgram` demonstrates.
public enum LanguageKitTemplate {

    public static let languageJSON = """
{
  "name": "NuLang",
  "fileExtensions": [".nul"],
  "lineComment": "//",
  "keywords": ["let", "print", "if", "else", "while", "true", "false"],
  "builtins": ["print"],
  "operators": ["+", "-", "*", "/", "%", "==", "!=", "<", "<=", ">", ">=", "=", "!"],
  "types": ["number", "string", "bool"],
  "stringRule": "Text wrapped in double quotes. A backslash escapes the next character: n = newline, t = tab, double quote = a quote character, backslash = a backslash character.",
  "numberRule": "Integers like 42 and decimals like 3.14 (digits with at most one dot).",
  "statementEnd": ";",
  "blockDelimiters": ["{", "}"],
  "interpreter": "interpreter.py",
  "sampleFile": "hello.nul"
}
"""

    public static let helloProgram = """
// NuLang sample program: variables, print, if/else, while loop
let name = "NuLang";
let count = 3;
let i = 0;
while i < count {
    print("Hello, " + name + "!");
    i = i + 1;
}
let score = 85;
if score >= 60 {
    print("Pass");
} else {
    print("Fail");
}
print("Done: " + count);
"""

    public static let interpreterPython = """
# NuLang mini interpreter - pure Python (stdlib only).
# Implements exactly the toy syntax described in language.json:
#   let x = expr;   x = expr;   print(expr);
#   if expr { ... } else { ... }   while expr { ... }
# Values: number, string, bool. Run: python3 interpreter.py hello.nul
import sys

KEYWORDS = {"let", "print", "if", "else", "while", "true", "false"}
ESCAPES = {"n": chr(10), "t": chr(9), '"': '"', chr(92): chr(92)}


def tokenize(source):
    tokens = []
    i = 0
    n = len(source)
    while i < n:
        c = source[i]
        if c in " " + chr(9) + chr(13) + chr(10):
            i += 1
            continue
        if c == "/" and i + 1 < n and source[i + 1] == "/":
            while i < n and source[i] != chr(10):
                i += 1
            continue
        if c.isdigit():
            j = i
            seen_dot = False
            while j < n and (source[j].isdigit() or (source[j] == "." and not seen_dot)):
                if source[j] == ".":
                    seen_dot = True
                j += 1
            text = source[i:j]
            tokens.append(("NUMBER", float(text) if seen_dot else int(text)))
            i = j
            continue
        if c == '"':
            j = i + 1
            chars = []
            while j < n and source[j] != '"':
                if source[j] == chr(92) and j + 1 < n:
                    nxt = source[j + 1]
                    chars.append(ESCAPES.get(nxt, nxt))
                    j += 2
                else:
                    chars.append(source[j])
                    j += 1
            if j >= n:
                raise SyntaxError("Unterminated string")
            tokens.append(("STRING", "".join(chars)))
            i = j + 1
            continue
        if c.isalpha() or c == "_":
            j = i
            while j < n and (source[j].isalnum() or source[j] == "_"):
                j += 1
            word = source[i:j]
            if word in KEYWORDS:
                tokens.append((word.upper(), word))
            else:
                tokens.append(("IDENT", word))
            i = j
            continue
        two = source[i:i + 2]
        if two in ("==", "!=", "<=", ">="):
            tokens.append((two, two))
            i += 2
            continue
        if c in "+-*/%<>=(){};!":
            tokens.append((c, c))
            i += 1
            continue
        raise SyntaxError("Unexpected character: " + c)
    tokens.append(("EOF", None))
    return tokens


class Parser:
    def __init__(self, tokens):
        self.tokens = tokens
        self.pos = 0

    def peek(self):
        return self.tokens[self.pos][0]

    def advance(self):
        tok = self.tokens[self.pos]
        self.pos += 1
        return tok

    def match(self, *types):
        if self.peek() in types:
            return self.advance()
        return None

    def expect(self, type_, what):
        if self.peek() != type_:
            raise SyntaxError("Expected " + what + " but found " + str(self.peek()))
        return self.advance()

    def parse_program(self):
        stmts = []
        while self.peek() != "EOF":
            stmts.append(self.parse_stmt())
        return stmts

    def parse_block(self):
        self.expect("{", "'{'")
        stmts = []
        while self.peek() != "}":
            if self.peek() == "EOF":
                raise SyntaxError("Unterminated block")
            stmts.append(self.parse_stmt())
        self.expect("}", "'}'")
        return stmts

    def parse_stmt(self):
        if self.match("LET"):
            name = self.expect("IDENT", "variable name")[1]
            self.expect("=", "'='")
            value = self.parse_expr()
            self.expect(";", "';'")
            return ("let", name, value)
        if self.match("PRINT"):
            self.expect("(", "'('")
            value = self.parse_expr()
            self.expect(")", "')'")
            self.expect(";", "';'")
            return ("print", value)
        if self.match("IF"):
            cond = self.parse_expr()
            then_body = self.parse_block()
            else_body = None
            if self.match("ELSE"):
                else_body = self.parse_block()
            return ("if", cond, then_body, else_body)
        if self.match("WHILE"):
            cond = self.parse_expr()
            body = self.parse_block()
            return ("while", cond, body)
        if self.peek() == "IDENT" and self.tokens[self.pos + 1][0] == "=":
            name = self.advance()[1]
            self.advance()
            value = self.parse_expr()
            self.expect(";", "';'")
            return ("assign", name, value)
        value = self.parse_expr()
        self.expect(";", "';'")
        return ("expr", value)

    def parse_expr(self):
        return self.parse_equality()

    def parse_equality(self):
        node = self.parse_comparison()
        while self.peek() in ("==", "!="):
            op = self.advance()[0]
            right = self.parse_comparison()
            node = ("bin", op, node, right)
        return node

    def parse_comparison(self):
        node = self.parse_term()
        while self.peek() in ("<", "<=", ">", ">="):
            op = self.advance()[0]
            right = self.parse_term()
            node = ("bin", op, node, right)
        return node

    def parse_term(self):
        node = self.parse_factor()
        while self.peek() in ("+", "-"):
            op = self.advance()[0]
            right = self.parse_factor()
            node = ("bin", op, node, right)
        return node

    def parse_factor(self):
        node = self.parse_unary()
        while self.peek() in ("*", "/", "%"):
            op = self.advance()[0]
            right = self.parse_unary()
            node = ("bin", op, node, right)
        return node

    def parse_unary(self):
        if self.peek() in ("-", "!"):
            op = self.advance()[0]
            operand = self.parse_unary()
            return ("un", op, operand)
        return self.parse_primary()

    def parse_primary(self):
        tok_type, tok_value = self.advance()
        if tok_type == "NUMBER":
            return ("num", tok_value)
        if tok_type == "STRING":
            return ("str", tok_value)
        if tok_type == "TRUE":
            return ("bool", True)
        if tok_type == "FALSE":
            return ("bool", False)
        if tok_type == "IDENT":
            return ("var", tok_value)
        if tok_type == "(":
            node = self.parse_expr()
            self.expect(")", "')'")
            return node
        raise SyntaxError("Unexpected token: " + str(tok_type))


def stringify(value):
    if value is True:
        return "true"
    if value is False:
        return "false"
    if isinstance(value, float) and value.is_integer():
        return str(int(value))
    return str(value)


def truthy(value):
    if isinstance(value, bool):
        return value
    if isinstance(value, (int, float)):
        return value != 0
    if isinstance(value, str):
        return len(value) > 0
    return False


class Interpreter:
    def __init__(self):
        self.env = {}

    def run(self, stmts):
        self.exec_block(stmts)

    def exec_block(self, stmts):
        for stmt in stmts:
            self.exec_stmt(stmt)

    def exec_stmt(self, stmt):
        kind = stmt[0]
        if kind == "let":
            self.env[stmt[1]] = self.eval_expr(stmt[2])
        elif kind == "assign":
            if stmt[1] not in self.env:
                raise NameError("Undefined variable: " + stmt[1])
            self.env[stmt[1]] = self.eval_expr(stmt[2])
        elif kind == "print":
            print(stringify(self.eval_expr(stmt[1])))
        elif kind == "if":
            if truthy(self.eval_expr(stmt[1])):
                self.exec_block(stmt[2])
            elif stmt[3] is not None:
                self.exec_block(stmt[3])
        elif kind == "while":
            while truthy(self.eval_expr(stmt[1])):
                self.exec_block(stmt[2])
        elif kind == "expr":
            self.eval_expr(stmt[1])

    def eval_expr(self, node):
        kind = node[0]
        if kind in ("num", "str", "bool"):
            return node[1]
        if kind == "var":
            if node[1] not in self.env:
                raise NameError("Undefined variable: " + node[1])
            return self.env[node[1]]
        if kind == "un":
            value = self.eval_expr(node[2])
            if node[1] == "-":
                return -value
            return not truthy(value)
        if kind == "bin":
            op = node[1]
            left = self.eval_expr(node[2])
            right = self.eval_expr(node[3])
            if op == "+":
                if isinstance(left, str) or isinstance(right, str):
                    return stringify(left) + stringify(right)
                return left + right
            if op == "-":
                return left - right
            if op == "*":
                return left * right
            if op == "/":
                return left / right
            if op == "%":
                return left % right
            if op == "==":
                return left == right
            if op == "!=":
                return left != right
            if op == "<":
                return left < right
            if op == "<=":
                return left <= right
            if op == ">":
                return left > right
            if op == ">=":
                return left >= right
        raise RuntimeError("Unknown node: " + str(kind))


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "hello.nul"
    with open(path, "r", encoding="utf-8") as handle:
        source = handle.read()
    program = Parser(tokenize(source)).parse_program()
    Interpreter().run(program)


if __name__ == "__main__":
    main()
"""

    public static let readmeMarkdown = """
# NuLang — Bộ khung tự tạo ngôn ngữ lập trình

Bộ kit này giúp bạn tự chế một ngôn ngữ lập trình nhỏ tên **NuLang** (đuôi file `.nul`) ngay trong app: có sẵn file định nghĩa ngôn ngữ, một chương trình mẫu, và một trình thông dịch viết bằng Python thuần chạy được thật.

## Các file trong bộ kit

- `language.json` — "Giấy khai sinh" của ngôn ngữ: tên, đuôi file, từ khóa, toán tử, quy tắc chuỗi/số.
- `hello.nul` — Chương trình mẫu viết bằng chính NuLang: biến, `print`, `if/else`, vòng `while`.
- `interpreter.py` — Trình thông dịch NuLang (lexer → parser → evaluator), chỉ dùng thư viện chuẩn của Python.
- `README.md` — File bạn đang đọc.

## language.json ánh xạ sang interpreter.py như thế nào

- `keywords` → tập `KEYWORDS` ở đầu `interpreter.py`: lexer gặp đúng các từ này thì tạo token từ khóa, gặp từ khác thì coi là tên biến.
- `lineComment` (`//`) → trong hàm `tokenize`, khi lexer thấy `//` nó bỏ qua tới cuối dòng.
- `builtins` (`print`) → parser có nhánh riêng cho `PRINT` trong `parse_stmt`, evaluator in ra màn hình trong `exec_stmt`.
- `operators` → các mức ưu tiên trong parser: `parse_equality` (so sánh bằng), `parse_comparison` (so sánh lớn/nhỏ), `parse_term` (cộng/trừ), `parse_factor` (nhân/chia/lấy dư), `parse_unary` (dấu trừ, phủ định `!`).
- `stringRule` / `numberRule` → hai nhánh đọc chuỗi và đọc số trong `tokenize`.
- Câu lệnh `let`, `if/else`, `while` → các nhánh tương ứng trong `parse_stmt` và `exec_stmt`.

## Cách chạy chương trình mẫu

Cách chắc chắn nhất — dùng Terminal trong app, đứng ở thư mục của project này:

    python interpreter.py hello.nul

Kết quả đúng sẽ là:

    Hello, NuLang!
    Hello, NuLang!
    Hello, NuLang!
    Pass
    Done: 3

Bạn cũng có thể mở `interpreter.py` rồi bấm nút **Run** của app để chạy Python: nếu bản Run không truyền tham số dòng lệnh, trình thông dịch tự mặc định đọc file `hello.nul` (xem hàm `main` ở cuối `interpreter.py`).

Muốn chạy file khác, truyền đường dẫn làm tham số, ví dụ: `python interpreter.py bai_tap.nul`.

## Cách thêm một từ khóa mới

Ví dụ thêm vòng lặp `repeat`:

1. Thêm `"repeat"` vào mảng `keywords` trong `language.json`.
2. Thêm `"repeat"` vào tập `KEYWORDS` trong `interpreter.py` (lexer sẽ tự sinh token `REPEAT`).
3. Trong `parse_stmt`, thêm một nhánh: gặp `REPEAT` thì đọc một biểu thức (số lần lặp) rồi đọc khối lệnh trong ngoặc nhọn.
4. Trong `exec_stmt`, thêm nhánh chạy: lặp số lần tương ứng và thực thi khối lệnh.
5. Viết thử một file `.nul` dùng `repeat` và chạy lại để kiểm tra.

## Cách đổi tên ngôn ngữ / đuôi file

1. Trong `language.json`: sửa `name` (ví dụ thành `HuyLang`) và `fileExtensions` (ví dụ thành `.huy`).
2. Đổi tên file mẫu `hello.nul` cho khớp đuôi mới.
3. Trong `interpreter.py`, hàm `main`: sửa tên file mặc định `"hello.nul"` thành tên file mẫu mới.
4. (Tùy chọn) Đổi tên thư mục project và cập nhật lại README này.

Chúc bạn vui — ngôn ngữ đầu tiên của bạn đã chạy được rồi đó!
"""

}
