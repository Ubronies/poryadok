# Пересобрать шпаргалку: python docs/build-cheatsheet.py (Windows, нужен Edge)
import html, pathlib, subprocess, tempfile
H = html.escape
MUST = [
 ("Пишу код", "ponytail"),
 ("Код на Rust", "rust-best-practices"),
 ("Окна на Slint", "slint:slint"),
 ("Любой интерфейс", "impeccable"),
 ("Анимации, отклик", "apple-design"),
 ("Русские тексты", "humanizer-ru"),
 ("Ошибки, планы, проверка", "superpowers"),
 ("Cloudflare", "cloudflare"),
 ("Как устроен проект", "graphify"),
]
ASK = [
 ("Завести новый проект", "/poryadok:new-project имя"),
 ("Узнать, всё ли сохранено в git", "/poryadok:checkup все"),
 ("Освободить место на диске", "/poryadok:clean-cache"),
 ("Найти причину ошибки", "/superpowers:systematic-debugging"),
 ("Проверить весь проект", "/ponytail:ponytail-audit"),
 ("Оценить, как выглядит окно", "/impeccable critique"),
 ("Сделать отклик и анимации приятнее", "/apple-design"),
 ("Убрать из текста стиль нейросети", "/humanizer-ru:humanize"),
 ("Уйти, а Claude пусть улучшает проект *", "/afk"),
 ("Понять, что пора автоматизировать *", "/upskill"),
]
S = [
 ("Порядок и проекты", [
  ("/poryadok:setup", "настроить компьютер"),
  ("/poryadok:new-project имя", "завести проект"),
  ("/poryadok:checkup все", "что не сохранено"),
  ("/poryadok:clean-cache", "убрать кэш сборок"),
  ("/graphify", "карта связей проекта"),
 ]),
 ("Код", [
  ("/ponytail lite | full | ultra", "насколько строго"),
  ("/ponytail:ponytail-review", "проверить правку"),
  ("/ponytail:ponytail-audit", "проверить весь проект"),
  ("/ponytail:ponytail-debt", "что отложено"),
  ("/rust-best-practices", "код на Rust"),
  ("/slint:slint", "окна на Slint"),
 ]),
 ("Superpowers: /superpowers:имя", [
  ("brainstorming", "обдумать до начала"),
  ("writing-plans", "составить план"),
  ("executing-plans", "выполнить план"),
  ("systematic-debugging", "найти причину ошибки"),
  ("test-driven-development", "сначала тест, потом код"),
  ("verification-before-completion", "проверить до «готово»"),
  ("requesting-code-review", "запросить ревью"),
  ("receiving-code-review", "разобрать замечания"),
  ("using-git-worktrees", "отдельная копия"),
  ("finishing-a-development-branch", "завершить ветку"),
  ("dispatching-parallel-agents", "много агентов, дорого"),
  ("subagent-driven-development", "план агентами, дорого"),
 ]),
 ("Тексты", [
  ("/humanizer-ru:humanize", "убрать стиль нейросети"),
  ("/humanizer-ru:audit", "только показать"),
 ]),
 ("Cloudflare: /cloudflare:имя", [
  ("cloudflare", "что выбрать, ошибки 52x"),
  ("cf-cli", "DNS и команды"),
  ("cloudflare-one", "Zero Trust, доступ"),
  ("web-perf", "скорость сайта"),
 ]),
 ("Impeccable: /impeccable и слово", [
  ("critique", "оценка с баллами"),
  ("audit", "доступность, скорость"),
  ("polish", "последняя доводка"),
  ("harden", "ошибки, крайние случаи"),
  ("clarify", "понятные подписи"),
  ("shape", "продумать до кода"),
  ("layout", "отступы и сетка"),
  ("typeset", "шрифты и размеры"),
  ("colorize", "цвета"),
  ("distill", "убрать лишнее"),
  ("bolder / quieter", "смелее / спокойнее"),
  ("animate, delight", "движение, мелочи"),
  ("onboard", "первый запуск, пустые окна"),
  ("optimize", "скорость интерфейса"),
  ("adapt", "разные экраны"),
  ("live, generate", "только сайты, в браузере"),
 ]),
 ("Порядок для готового окна", [
  ("1. critique", "найти проблемы"),
  ("2. harden", "ошибки и сбои"),
  ("3. clarify", "подписи"),
  ("4. audit", "клавиатура, контраст"),
  ("5. polish", "доводка"),
 ]),
]
def sec(t, rows):
    return f"<section><h2>{H(t)}</h2><dl>" + "".join(f"<div><dt>{H(a)}</dt><dd>{H(b)}</dd></div>" for a, b in rows) + "</dl></section>"
css = """
@page{size:A4;margin:12mm 12mm 11mm}
*{box-sizing:border-box}body{margin:0;font:9.4pt/1.34 'Segoe UI',sans-serif;color:#1b1f24;-webkit-print-color-adjust:exact}
h1{font-size:23pt;line-height:1.1;margin:0 0 1.5mm;font-weight:650;letter-spacing:-.02em}
.lead{margin:0 0 5mm;font-size:10.5pt;color:#47505a;max-width:165mm}
h2{font-size:11.5pt;margin:0 0 1.6mm;font-weight:650;color:#0a4f8f}
.must{background:#e8f1fa;padding:4mm 5mm 4.5mm;margin-bottom:5.5mm;border-radius:2mm}
.must .r{display:grid;grid-template-columns:repeat(3,1fr);gap:2.6mm 6mm}.must b{font-size:11.5pt;display:block}.must i{font-style:normal;color:#47505a}
.must p{margin:.8mm 0 1.4mm}code,dt{font-family:Consolas,monospace;font-size:8.7pt;color:#0a4f8f}
.ask{margin-bottom:5.5mm}.cols{columns:2;column-gap:9mm}
section{margin:0 0 5mm}h2{break-after:avoid}.cols section{break-inside:avoid}
dl{margin:0}dl div{display:grid;grid-template-columns:54% 1fr;gap:2mm;padding:.75mm 0;border-bottom:.2mm solid #d9dfe5;break-inside:avoid}
dt{white-space:nowrap;font-size:8.3pt}dd{margin:0}
.ask dl div{grid-template-columns:46% 1fr;font-size:10pt}.ask dt{font:inherit;font-size:10pt;color:inherit}.ask dd{font-family:Consolas,monospace;color:#0a4f8f}
.p2{break-before:page}.note{margin:0;color:#47505a;font-size:9pt}
"""
must = "".join(f"<div><i>{H(k)}</i><b>{H(n)}</b></div>" for k,n in MUST)
NOTE = "* Запускается только командой, сам не включается."
doc = f"""<!doctype html><html lang="ru"><meta charset="utf-8"><title>Шпаргалка по скиллам Claude Code</title><style>{css}</style>
<h1>Шпаргалка по скиллам</h1>
<p class="lead">Чаще всего команды не нужны: просите обычными словами, и Claude сам возьмёт нужный скилл. Команда нужна, чтобы вызвать его наверняка. После неё пишите задачу.</p>
<div class="must"><h2>Обязательные: каждый для своего случая</h2><div class="r">{must}</div></div>
<div class="ask"><h2>Хочу…</h2><dl>{"".join(f"<div><dt>{H(a)}</dt><dd>{H(b)}</dd></div>" for a,b in ASK)}</dl></div>
<div class="cols">{sec(*S[0])}{sec(*S[1])}</div>
<p class="note">{NOTE}</p>
<div class="p2 cols">{"".join(sec(*x) for x in S[2:])}</div>
<p class="note">{NOTE} Superpowers включаются сами по ситуации. Список на 24.12.2026.</p></html>"""
tmp = pathlib.Path(tempfile.mkdtemp())
(tmp/"cheatsheet.html").write_text(doc, encoding="utf-8")
pdf = pathlib.Path(__file__).resolve().parent/"skills-cheatsheet.pdf"
edge = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
subprocess.run([edge,"--headless","--disable-gpu","--no-pdf-header-footer",f"--user-data-dir={tmp/'edge'}",f"--print-to-pdf={pdf}",(tmp/"cheatsheet.html").as_uri()],timeout=60,capture_output=True,check=True)
print(pdf.exists() and pdf.stat().st_size)
