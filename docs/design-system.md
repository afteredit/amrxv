# NOVA Design System

> **Phase 0 — Product Architecture.** The rules every screen follows. If a
> decision is not written here, it is not a design decision — it is an
> accident.

---

## 1. Identity

| | |
| --- | --- |
| **Name** | NOVA |
| **Line** | Your Life. In One OS. |
| **Principles** | Offline-first · Privacy-first · Unified experience |
| **Voice** | Direct, calm, precise. No exclamation marks in UI copy. |

### The four values

| Role | Hex | Share | Job |
| --- | --- | --- | --- |
| **AMOLED canvas** | `#08090B` | ~70 % | The page. True near-black so OLED panels switch pixels off — this is a battery decision as much as an aesthetic one. |
| **Surface** | `#17191E` | ~20 % | Cards. One visible step above the canvas, so layers read **without a border having to say so**. |
| **Typography** | `#E7E8EC` | text | Slightly off-white. Long reads on true black glare at pure white. |
| **Signature** | `#C81032` | ~10 % | Critical actions, the current selection, genuine alerts. **Never decoration.** |

Layered surfaces, in order: `#08090B` → `#17191E` → `#1F222A` → `#262A33`.
Separators: `#23262E` (quiet) and `#333742` (present).

Status colours are deliberately muted so they never compete with the
signature: success `#4A9E6B`, warning `#D9922B`, error `#D84343`.

---

## 2. Design rules

1. **Corners are soft, not round.** 10 / 14 / 20 / 28. Anything past that
   reads as a toy.
2. **Cards are layered, not caged.** Depth comes from the surface step and
   one soft shadow — never from a heavy outline. A lit edge (brighter across
   the top, quieter down the sides) replaces a uniform wire.
3. **Red is rationed.** Cherry `#C81032` appears on primary actions, the
   current selection, and real alerts. If it is everywhere it means nothing.
4. **Whitespace does the separating.** When two things need to be told apart,
   reach for space before you reach for a line.
5. **Animations are short, purposeful, and switchable.** 150–260 ms,
   `easeOutCubic`. Nothing moves to be pretty. Every one of them is
   disabled by the OS-level reduced-motion setting.
6. **Persian first, English second.** The UI ships in Persian with RTL as the
   default direction; English is a complete LTR locale, not an afterthought.
   Every string goes through the localisation layer — no literals in widgets.

---

## 3. Typography

**Vazirmatn** (OFL), four weights bundled: Regular · Medium · SemiBold · Bold.

| Style | Size | Weight | Use |
| --- | --- | --- | --- |
| display | 32 | 700 | Hero numbers only |
| h1 | 24 | 700 | Page titles |
| h2 | 18 | 600 | Section titles |
| h3 | 15 | 600 | Card titles |
| body | 14 | 400 | Default copy, line-height 1.7 |
| bodySmall | 12.5 | 400 | Secondary copy |
| caption | 11.5 | 500 | Labels, +0.2 tracking |
| button | 13.5 | 600 | Control labels |
| numberLarge | 28 | 700 | Metrics, tabular figures |

**Weights are a knob, not a constant.** Each of the ten switchable styles
shifts them (`weightDelta`, `fontScale`, `letterSpacing`) — that is how
Brutalism reads as brutal and Minimalism reads as quiet without changing a
single string.

---

## 4. Layout

| Token | Value | Use |
| --- | --- | --- |
| gutter | 12–20 (style-owned) | Page edge |
| sm / md / lg / xl | 8 / 12 / 16 / 24 | Inside a block |
| radius sm/md/lg/xl | 10 / 14 / 20 / 28 | Corner scale |

- **Mobile:** five-tab bottom bar. Nothing else lives in the bar.
- **Desktop:** 248 px sidebar, same five destinations.
- **Responsive:** below 900 px the desktop layout collapses to the compact
  shell. Nothing is hidden — it reflows.

---

## 5. Navigation — five tabs

The previous build showed eleven sections at all times. NOVA collapses them
into five, because **the bar should carry the four things a person opens
every day, not the taxonomy of the database.**

| Tab | Domain | Contains |
| --- | --- | --- |
| **خانه** | داشبورد شخصی | command / focus / analytics modes |
| **برنامه** | تقویم و وظایف | تقویم · وظایف · عادت‌ها |
| **فضای کار** | پروژه‌ها و کسب‌وکار | پروژه‌ها · مخاطبین · تحلیل |
| **آمار** | مالی و گزارش‌ها | مالی · گزارش‌ها |
| **بیشتر** | سایر ابزارها | اهداف · سلامت · دانش · دستیار · داشبورد · تنظیمات |

**Rules**

- Nothing is deleted — it is *grouped*. Every one of the eleven sections is
  still one tap away.
- A tab that owns more than one domain shows them as a **segmented row**,
  and `IndexedStack` keeps each one's scroll position.
- **Search and the assistant are outside the tabs.** They are reachable from
  every screen: a persistent action row above the page on mobile, and both
  buttons in the desktop top bar.
- The **app drawer is a route, not a tab.** It is a launcher surface that
  belongs on top of the five, not beside them. Swipe-up from Home opens it.

---

## 6. The dashboard

Order, fixed by importance — not by data availability:

1. ساعت، تاریخ و خوشامدگویی
2. وضعیت روز و درصد پیشرفت
3. وظایف مهم امروز
4. رویداد بعدی تقویم
5. نمای کلی درآمد و هزینه
6. پروژه‌های فعال
7. اهداف و عادت‌ها
8. یادداشت‌های سریع
9. میانبر اپلیکیشن‌ها

**The user chooses what appears and in what order.** A dashboard the owner
cannot rearrange is a report, not a command centre.

---

## 7. Component vocabulary

| Component | Looks like | Never |
| --- | --- | --- |
| `GlassCard` | surface step + lit edge + one soft shadow | a heavy border |
| `PanelCard` | titled block inside a card | a nested card inside a card |
| `MetricCard` | big number, quiet label, one accent | a chart pretending to be a number |
| `AmosButton` | style-owned radius, fill and shadow | an elevation that cannot express the style |
| `StatusPill` | small, muted, informative | a second accent colour |
| `EmptyState` | icon, honest title, honest message | a dead button (`actionLabel` without `onAction`) |
| `ProgressBar` | thin, style-coloured | a chunky bar with a label inside it |

Charts are hand-drawn `CustomPainter`s — **no charting dependency**, so the
visual language stays ours.

---

## 8. Switchable styles

Ten surface treatments live under `Settings → ظاهر → استایل ظاهری`.
They change **how** the interface speaks, never **what** it says:

| Changes | Stays |
| --- | --- |
| typography weight / size / tracking | the four palette values |
| page background | the icon set |
| page rhythm (gutter) | Vazirmatn |
| buttons, inputs, dialogs, dividers | Cherry as the signature |
| nav bar radius / fill / blur | the information architecture |
| surface fill, outline, depth, blur | |

Each style is one `AmosStyleTokens` recipe. `AmosType`'s scales stay `const`
so they remain compile-time constants; the public getters hand out a
memoised copy modified by the active style.

---

## 9. Accessibility

- Contrast: 4.5:1 for body text, 3:1 for large text and UI controls —
  checked against `#E7E8EC` on `#08090B` (≈ 15:1) and on `#17191E` (≈ 13:1).
- Every interactive element has four states: default, hover, active,
  success or error.
- Neumorphism and Brutalism keep a visible outline on controls, because
  shadow-only affordance fails low-vision users.
- Motion respects the OS reduced-motion setting.
- Focus is always visible.

---

## 10. What is deliberately absent

| | Why |
| --- | --- |
| Advertising | Privacy-first is a principle, not a setting |
| Analytics / telemetry | Same |
| Stock imagery or fake data | An empty state tells the truth |
| A second accent colour | One signature, or none |
| Decorative animation | Motion explains, it does not perform |
