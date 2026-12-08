# Database Design Overview

## النطاق
التصميم المنطقي الرئيسي المعتمد يتكون من تسع مجموعات وظيفية:

1. Identity & Access Management
2. Planning & Projects
3. Training Management
4. Evaluation & Performance Management
5. Meetings & Approvals
6. Documents Management
7. Communication & Notifications
8. Surveys Management
9. Reports & Analytics

## مبادئ البيانات
- معرفات داخلية ثابتة للعلاقات.
- قيود مرجعية وفهارس للحقول المستخدمة في العلاقات والاستعلامات.
- حالات lifecycle واضحة للسجلات والحسابات.
- فصل بيانات الهوية والمصادقة عن بيانات الملف العضوي.
- الاحتفاظ بسجل تدقيق للأحداث الحساسة دون تخزين أسرار.
- استخدام بيانات اصطناعية فقط في seed وبيئات الاختبار.

## ضوابط قبل SQL التنفيذية
قبل إضافة migration جديدة:
1. مطابقة تفاصيل المجموعات 1–4 مع وثائقها التفصيلية المعتمدة.
2. توثيق الحقول والعلاقات والقيود والفهارس لكل مجموعة.
3. مراجعة مصفوفة الأدوار والصلاحيات.
4. كتابة اختبارات RLS سلبية وإيجابية.
5. مراجعة الترحيل والتراجع وخطة النسخ الاحتياطي.
6. الحصول على اعتماد صريح قبل تطبيق migration على أي بيئة مشتركة.

هذا الملف ملخص نطاق وليس بديلًا عن Master Database Design v1.0 التفصيلي.


## مراجعة الجاهزية المادية — 2026-12-08
- تقرير المراجعة الشاملة: [PHYSICAL-DESIGN-READINESS-REVIEW-2026-12-08.md](PHYSICAL-DESIGN-READINESS-REVIEW-2026-12-08.md).
- النتيجة الحالية: NOT READY لكتابة/تطبيق DDL للنظام بالكامل؛ توجد قرارات تصميمية معتمدة، لكن ما زالت هناك متطلبات توثيق واعتماد مادي وتبعيات migrations واختبارات.
- المراجعة تمت بقراءة ملفات المشروع وفحص live catalog للقراءة فقط. لم يتم تعديل Supabase الحي.


## Physical Implementation Plan v1.0
- See [PHYSICAL-IMPLEMENTATION-PLAN-v1.0.md](PHYSICAL-IMPLEMENTATION-PLAN-v1.0.md) for gates G0–G8, implementation sequence, EPM checklist, and deployment safety boundary.
- Immediate blocker: recover and verify the exact applied migration sources 0002–0010 before creating any new migration.


## Physical data dictionaries and registers
- [IAM-v1.0-PHYSICAL-DATA-DICTIONARY.md](physical-design/IAM-v1.0-PHYSICAL-DATA-DICTIONARY.md) — read-only transcription of the 13 live IAM tables, columns, keys, indexes, and known gaps.
- [PLANNING-PROJECTS-v1.0-PHYSICAL-DESIGN-REGISTER.md](physical-design/PLANNING-PROJECTS-v1.0-PHYSICAL-DESIGN-REGISTER.md) — approved 16-entity inventory and physical-design blockers; field dictionary intentionally pending original source recovery.
- [EVALUATION-PERFORMANCE-v1.0-PHYSICAL-DESIGN-REGISTER.md](physical-design/EVALUATION-PERFORMANCE-v1.0-PHYSICAL-DESIGN-REGISTER.md) — detailed EPM physical design and approved lifecycle decisions; implementation remains pending.
- [LOGICAL-SOURCE-CATALOG-v1.0.md](LOGICAL-SOURCE-CATALOG-v1.0.md) — nine-module source reconciliation register.

- [EPM-v1.0-PHYSICAL-DATA-DICTIONARY-AND-DEPENDENCY-AUDIT.md](physical-design/EPM-v1.0-PHYSICAL-DATA-DICTIONARY-AND-DEPENDENCY-AUDIT.md) — consolidated 16-entity field dictionary, supporting structures, typed source/subject references, lifecycle constraints, cross-module dependency graph, and open DDL items.
