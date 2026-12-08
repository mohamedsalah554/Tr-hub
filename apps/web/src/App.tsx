import { useMemo, useState } from "react";

type MemberStatus = "active" | "inactive" | "suspended" | "archived";
type Member = { id: string; name: string; position: string; phone: string; status: MemberStatus; joinedAt: string };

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

const initialMembers: Member[] = [
  { id: "TR-001", name: "أحمد محمد علي", position: "منسق المحافظة", phone: "01000000001", status: "active", joinedAt: "2026-03-12" },
  { id: "TR-002", name: "سارة محمود حسن", position: "نائب منسق المحافظة", phone: "01000000002", status: "active", joinedAt: "2026-04-02" },
  { id: "TR-003", name: "محمود إبراهيم", position: "عضو اللجنة", phone: "01000000003", status: "inactive", joinedAt: "2026-05-18" },
  { id: "TR-004", name: "نورهان خالد", position: "عضو اللجنة", phone: "01000000004", status: "suspended", joinedAt: "2026-06-01" }
];

const statusLabels: Record<MemberStatus, string> = { active: "نشط", inactive: "غير نشط", suspended: "موقوف", archived: "مؤرشف" };

export default function App() {
  const [active, setActive] = useState("overview");
  const [query, setQuery] = useState("");
  const [members, setMembers] = useState<Member[]>(initialMembers);
  const [memberQuery, setMemberQuery] = useState("");
  const [statusFilter, setStatusFilter] = useState("all");
  const [formOpen, setFormOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [notice, setNotice] = useState("");
  const [form, setForm] = useState({ name: "", position: "عضو اللجنة", phone: "", status: "inactive" as MemberStatus });

  const filtered = modules.filter((m) => m.title.includes(query) || m.desc.includes(query));
  const visibleMembers = useMemo(() => members.filter(m =>
    (m.name.includes(memberQuery) || m.id.toLowerCase().includes(memberQuery.toLowerCase()) || m.position.includes(memberQuery)) &&
    (statusFilter === "all" || m.status === statusFilter)
  ), [members, memberQuery, statusFilter]);

  function openNewMember() {
    setEditingId(null);
    setForm({ name: "", position: "عضو اللجنة", phone: "", status: "inactive" });
    setFormOpen(true);
    setNotice("");
  }
  function openEditMember(member: Member) {
    setEditingId(member.id);
    setForm({ name: member.name, position: member.position, phone: member.phone, status: member.status });
    setFormOpen(true);
    setNotice("");
  }
  function saveMember(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (editingId) {
      setMembers(current => current.map(m => m.id === editingId ? { ...m, ...form } : m));
      setNotice("تم تحديث بيانات العضو في المعاينة المحلية.");
    } else {
      const next = String(Math.max(0, ...members.map(m => Number(m.id.split("-")[1]) || 0)) + 1).padStart(3, "0");
      setMembers(current => [{ id: `TR-${next}`, ...form, joinedAt: new Date().toISOString().slice(0, 10) }, ...current]);
      setNotice("تمت إضافة العضو إلى بيانات المعاينة المحلية.");
    }
    setFormOpen(false);
  }
  function changeStatus(member: Member, status: MemberStatus) {
    setMembers(current => current.map(m => m.id === member.id ? { ...m, status } : m));
    setNotice(`تم تغيير حالة ${member.name} في المعاينة المحلية إلى: ${statusLabels[status]}.`);
  }

  return (
    <div className="app-shell">
      <aside className="sidebar">
        <div className="brand"><div className="brand-mark">TR</div><div><b>TR Hub</b><small>Training & Development</small></div></div>
        <div className="side-label">القائمة الرئيسية</div>
        <button className={active === "overview" ? "nav active" : "nav"} onClick={() => setActive("overview")}><span>⌂</span> نظرة عامة</button>
        <div className="side-label">إدارة اللجنة</div>
        {modules.map((m) => <button key={m.key} className={active === m.key ? "nav active" : "nav"} onClick={() => { setActive(m.key); setNotice(""); }}><span>{m.icon}</span>{m.title}</button>)}
        <div className="sidebar-foot"><span className="status-dot" /> بيئة معاينة — غير متصلة بقاعدة البيانات</div>
      </aside>
      <main className="main">
        <header className="topbar"><div><span className="crumb">TR Hub</span><span className="slash">/</span><b>{active === "overview" ? "نظرة عامة" : modules.find(m => m.key === active)?.title}</b></div><div className="profile"><div className="avatar">TR</div><div><b>مساحة اللجنة</b><small>معاينة التصميم الأولي</small></div></div></header>
        <section className="welcome"><div><span className="eyebrow">كيان رواد التطوير والتنمية الشبابية · القليوبية</span><h1>إدارة التدريب والتطوير، <em>من مكان واحد.</em></h1><p>منصة موحدة لتنظيم الخطط والبرامج والفرق وقياس أثر التدريب.</p></div><div className="welcome-art"><div className="orbit orbit-one"/><div className="orbit orbit-two"/><strong>TR</strong></div></section>
        {active === "overview" ? <>
          <div className="section-head"><div><h2>مركز إدارة اللجنة</h2><p>الوحدات الأساسية للنظام</p></div><div className="search"><span>⌕</span><input value={query} onChange={e => setQuery(e.target.value)} placeholder="ابحث عن وحدة..." /></div></div>
          <div className="module-grid">{filtered.map((m) => <button className="module-card" key={m.key} onClick={() => setActive(m.key)}><div className="module-top"><span className="module-icon">{m.icon}</span><span className="arrow">↖</span></div><h3>{m.title}</h3><p>{m.desc}</p><span className="card-link">فتح الوحدة <b>←</b></span></button>)}</div>
        </> : active === "iam" ? <>
          <div className="preview-notice"><b>وضع المعاينة فقط</b><span>البيانات التالية تجريبية ومحفوظة داخل واجهة المتصفح مؤقتًا. لا يوجد اتصال بقاعدة البيانات أو إنشاء حسابات فعلية.</span></div>
          <div className="section-head member-heading"><div><h2>إدارة أعضاء اللجنة</h2><p>ملفات الأعضاء وحالات العضوية — نموذج أولي</p></div><button className="primary-btn" onClick={openNewMember}>＋ إضافة عضو</button></div>
          <div className="stats-row">
            <div className="stat-card"><small>إجمالي الأعضاء</small><strong>{members.length}</strong></div>
            <div className="stat-card"><small>أعضاء نشطون</small><strong>{members.filter(m => m.status === "active").length}</strong></div>
            <div className="stat-card"><small>غير نشط</small><strong>{members.filter(m => m.status === "inactive").length}</strong></div>
            <div className="stat-card"><small>موقوفون / مؤرشفون</small><strong>{members.filter(m => m.status === "suspended" || m.status === "archived").length}</strong></div>
          </div>
          {notice && <div className="inline-notice">{notice}</div>}
          <div className="member-toolbar"><div className="search member-search"><span>⌕</span><input value={memberQuery} onChange={e => setMemberQuery(e.target.value)} placeholder="ابحث بالاسم أو كود العضو أو الصفة..." /></div><select value={statusFilter} onChange={e => setStatusFilter(e.target.value)}><option value="all">كل الحالات</option><option value="active">نشط</option><option value="inactive">غير نشط</option><option value="suspended">موقوف</option><option value="archived">مؤرشف</option></select></div>
          <div className="members-table-wrap"><table className="members-table"><thead><tr><th>العضو</th><th>الصفة التنظيمية</th><th>رقم الهاتف</th><th>الحالة</th><th>إجراءات</th></tr></thead><tbody>
            {visibleMembers.map(member => <tr key={member.id}><td><b>{member.name}</b><small>{member.id} · تاريخ الانضمام {member.joinedAt}</small></td><td>{member.position}</td><td dir="ltr">{member.phone}</td><td><span className={`status-pill ${member.status}`}>{statusLabels[member.status]}</span></td><td><div className="row-actions"><button onClick={() => openEditMember(member)}>تعديل</button><select aria-label={`تغيير حالة ${member.name}`} value={member.status} onChange={e => changeStatus(member, e.target.value as MemberStatus)}><option value="active">تنشيط</option><option value="inactive">غير نشط</option><option value="suspended">إيقاف</option><option value="archived">أرشفة</option></select></div></td></tr>)}
            {visibleMembers.length === 0 && <tr><td colSpan={5} className="empty-state">لا توجد نتائج مطابقة لبحثك.</td></tr>}
          </tbody></table></div>
          <div className="account-note"><b>حسابات المستخدمين:</b> ربط العضو بحساب دخول وإنشاء اسم مستخدم وكلمة مرور مؤقتة سيُنفذ في مرحلة IAM الخلفية بعد استكمال ضوابط الأمان والصلاحيات.</div>
          {formOpen && <div className="modal-backdrop" onClick={() => setFormOpen(false)}><form className="member-form" onSubmit={saveMember} onClick={e => e.stopPropagation()}><div className="form-title"><div><h3>{editingId ? "تعديل بيانات العضو" : "إضافة عضو جديد"}</h3><p>نموذج تجريبي — لا يحفظ في قاعدة البيانات</p></div><button type="button" className="close-btn" onClick={() => setFormOpen(false)}>×</button></div><label>اسم العضو<input required value={form.name} onChange={e => setForm({...form, name:e.target.value})} placeholder="اكتب الاسم بالكامل" /></label><label>الصفة التنظيمية<select value={form.position} onChange={e => setForm({...form, position:e.target.value})}><option>عضو اللجنة</option><option>رئيس لجنة التدريب والتطوير</option><option>نائب رئيس لجنة التدريب والتطوير</option><option>منسق المحافظة</option><option>نائب منسق المحافظة</option></select></label><label>رقم الهاتف<input value={form.phone} onChange={e => setForm({...form, phone:e.target.value})} placeholder="01xxxxxxxxx" dir="ltr" /></label><label>حالة العضوية<select value={form.status} onChange={e => setForm({...form, status:e.target.value as MemberStatus})}><option value="inactive">غير نشط</option><option value="active">نشط</option><option value="suspended">موقوف</option><option value="archived">مؤرشف</option></select></label><div className="form-actions"><button type="button" className="secondary-btn" onClick={() => setFormOpen(false)}>إلغاء</button><button className="primary-btn" type="submit">حفظ في المعاينة</button></div></form></div>}
        </> : <section className="placeholder"><div className="placeholder-icon">{modules.find(m => m.key === active)?.icon}</div><h2>{modules.find(m => m.key === active)?.title}</h2><p>{modules.find(m => m.key === active)?.desc}</p><span>الوحدة ضمن خطة التنفيذ — لم يتم تفعيل العمليات أو ربط البيانات بعد.</span><button onClick={() => setActive("overview")}>العودة إلى النظرة العامة</button></section>}
        <footer>TR Hub <span>نسخة تأسيسية 0.2 · واجهة تجريبية دون بيانات حقيقية</span></footer>
      </main>
    </div>
  );
}