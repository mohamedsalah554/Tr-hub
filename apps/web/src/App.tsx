import { useState } from "react";

const modules = [
  { key: "planning", title: "التخطيط والمشروعات", desc: "الخطة السنوية والربع سنوية والشهرية ومتابعة التنفيذ", icon: "◫" },
  { key: "training", title: "إدارة التدريب", desc: "البرامج التدريبية والمدربين والمتدربين والحضور", icon: "▣" },
  { key: "evaluation", title: "التقييم والأداء", desc: "تقييم البرامج والمدربين والمتدربين ومؤشرات الأداء", icon: "◉" },
  { key: "meetings", title: "الاجتماعات والاعتمادات", desc: "الاجتماعات والمحاضر والقرارات ومسارات الاعتماد", icon: "▤" },
  { key: "documents", title: "إدارة المستندات", desc: "أرشفة الملفات والإصدارات والتصنيفات", icon: "▧" },
  { key: "communications", title: "التواصل والإشعارات", desc: "الإعلانات والتنبيهات والتكليفات", icon: "◇" },
  { key: "surveys", title: "الاستبيانات", desc: "إنشاء الاستبيانات العامة ومتابعة الردود", icon: "☷" },
  { key: "reports", title: "التقارير والتحليلات", desc: "لوحات المتابعة ومؤشرات اللجنة", icon: "▥" },
  { key: "iam", title: "الأعضاء والصلاحيات", desc: "ملفات الأعضاء وحساباتهم وأدوار النظام", icon: "♙" }
];

export default function App() {
  const [active, setActive] = useState("overview");
  const [query, setQuery] = useState("");
  const filtered = modules.filter((m) => m.title.includes(query) || m.desc.includes(query));
  return (
    <div className="app-shell">
      <aside className="sidebar">
        <div className="brand"><div className="brand-mark">TR</div><div><b>TR Hub</b><small>Training & Development</small></div></div>
        <div className="side-label">القائمة الرئيسية</div>
        <button className={active === "overview" ? "nav active" : "nav"} onClick={() => setActive("overview")}><span>⌂</span> نظرة عامة</button>
        <div className="side-label">إدارة اللجنة</div>
        {modules.map((m) => <button key={m.key} className={active === m.key ? "nav active" : "nav"} onClick={() => setActive(m.key)}><span>{m.icon}</span>{m.title}</button>)}
        <div className="sidebar-foot"><span className="status-dot" /> بيئة تأسيسية — غير متصلة بقاعدة البيانات</div>
      </aside>
      <main className="main">
        <header className="topbar"><div><span className="crumb">TR Hub</span><span className="slash">/</span><b>{active === "overview" ? "نظرة عامة" : modules.find(m => m.key === active)?.title}</b></div><div className="profile"><div className="avatar">TR</div><div><b>مساحة اللجنة</b><small>معاينة التصميم الأولي</small></div></div></header>
        <section className="welcome"><div><span className="eyebrow">كيان رواد التطوير والتنمية الشبابية · القليوبية</span><h1>إدارة التدريب والتطوير، <em>من مكان واحد.</em></h1><p>منصة موحدة لتنظيم الخطط والبرامج والفرق وقياس أثر التدريب.</p></div><div className="welcome-art"><div className="orbit orbit-one"/><div className="orbit orbit-two"/><strong>TR</strong></div></section>
        {active === "overview" ? <>
          <div className="section-head"><div><h2>مركز إدارة اللجنة</h2><p>الوحدات الأساسية للنظام</p></div><div className="search"><span>⌕</span><input value={query} onChange={e => setQuery(e.target.value)} placeholder="ابحث عن وحدة..." /></div></div>
          <div className="module-grid">{filtered.map((m, i) => <button className="module-card" key={m.key} onClick={() => setActive(m.key)}><div className="module-top"><span className="module-icon">{m.icon}</span><span className="arrow">↖</span></div><h3>{m.title}</h3><p>{m.desc}</p><span className="card-link">فتح الوحدة <b>←</b></span></button>)}</div>
        </> : <section className="placeholder"><div className="placeholder-icon">{modules.find(m => m.key === active)?.icon}</div><h2>{modules.find(m => m.key === active)?.title}</h2><p>{modules.find(m => m.key === active)?.desc}</p><span>الوحدة ضمن خطة التنفيذ — لم يتم تفعيل العمليات أو ربط البيانات بعد.</span><button onClick={() => setActive("overview")}>العودة إلى النظرة العامة</button></section>}
        <footer>TR Hub <span>نسخة تأسيسية 0.1 · واجهة تجريبية دون بيانات حقيقية</span></footer>
      </main>
    </div>
  );
}