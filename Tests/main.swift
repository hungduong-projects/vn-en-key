import Foundation
// Types each space-separated word through the Telex rules, as if Space ended it.
func type(_ keys: String) -> String {
    keys.split(separator: " ", omittingEmptySubsequences: false).map { Telex.word(String($0), finished: true) }
        .joined(separator: " ")
}

let cases: [(String, String)] = [
    ("tieengs vieetj", "tiếng việt"), ("xin chaof", "xin chào"), ("ddi", "đi"), ("ddaay", "đây"),
    ("hoas", "hoá"), ("thuys", "thuý"), ("khoer", "khoẻ"), ("hoaf", "hoà"), ("hoangf", "hoàng"),
    ("toans", "toán"), ("quas", "quá"), ("giuwax", "giữa"), ("gif", "gì"), ("nguwowif", "người"),
    ("nguoiwf", "người"), ("tuowng", "tương"), ("duwowngf", "dường"), ("truwowngf", "trường"),
    ("muaf", "mùa"), ("mwa", "mưa"), ("w", "ư"), ("tw", "tư"), ("awn", "ăn"),
    ("ass", "as"), ("aaa", "aa"), ("ddd", "dd"), ("dduwowcj", "được"), ("Vieetj Nam", "Việt Nam"),
    ("DDAAY", "ĐÂY"), ("muwa", "mưa"), ("uwoww", "uow"), ("Hoas", "Hoá"), ("hosa", "hoá"), ("tuyeenr", "tuyển"), ("khuyar", "khuỷa"),
    ("chuyeenj", "chuyện"), ("ow", "ơ"), ("oww", "ow"), ("cuar", "của"), ("thees", "thế"),
    ("nhuwng", "nhưng"), ("mootj", "một"), ("hai", "hai"), ("baj", "bạ"), ("class", "class"),
    ("hello", "hello"), ("https", "https"), ("caf", "cà"), ("phee", "phê"), ("noiz", "noiz"),
    ("nois", "nói"), ("noisz", "noi"), ("ngoaif", "ngoài"), ("khuya", "khuya"), ("uoongs", "uống"),
    ("chuaw", "chưa"), ("chuawx", "chữa"), ("chuwx", "chữ"), ("quawn", "quăn"), ("muaw", "mưa"),
    ("write", "write"), ("with", "with"), ("when", "when"), ("why", "why"), ("working", "working"),
    ("english", "english"), ("existing", "existing"), ("research", "research"), ("your", "your"), ("are", "are"),
    ("we", "we"), ("will", "will"), ("good", "good"), ("need", "need"), ("yes", "yes"), ("improving", "improving"),
    ("vietnamese", "vietnamese"), ("aw", "aw"), ("support", "support"), ("boxx", "box"),
    ("ww", "w"), ("wworking", "working"), ("wwhy", "why"), ("tww", "tw"), ("WWhat", "What"), ("uww", "uw"), ("oww", "ow"),
]
var failed = 0
for (keys, want) in cases where type(keys) != want {
    print("FAIL \(keys): got \(type(keys)), want \(want)")
    failed += 1
}
print("\(cases.count - failed)/\(cases.count) passed")
if failed > 0 { exit(1) }
