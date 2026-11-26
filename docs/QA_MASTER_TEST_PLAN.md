# Musamimuk — Master QA Test Plan (Complete)

**Product:** Musamimuk (مصممك) — mobile design studio + print marketplace  
**Platforms:** Android `com.musamimuk.app` · iOS `com.musamimuk.ios.app`  
**Build under test:** __________ (`version+build`, e.g. `1.0.12+35`) · debug / release  
**API:** `https://srv1813447.hstgr.cloud/api/v1/`  
**Languages:** English + Arabic (RTL)  
**Document version:** **2.0** · 2026-11-26  
**Audience:** Manual QA / device lab / acceptance / regression  

This is the **full** feature checklist. Every shipping surface in the Flutter app is listed. Suites **S00–S24** must be executed for a full acceptance pass.

---

## 0. How to use

1. Fill run header (Appendix A) once per device/build.
2. Run suites in order **S00 → S24** (or use the smoke / role tracks in §0.4).
3. For each case mark **PASS / FAIL / BLOCKED / N/A** and file bugs with Case ID.
4. Apply **Global UX rules (G-UX)** on every screen without a separate case.
5. Never commit passwords into tickets; use role names only.
6. Sandbox only for IAP / Stripe unless ops opens a live window.

### 0.1 Severity

| Sev | Meaning |
|-----|---------|
| **BLOCK** | Crash, auth break, data loss, payment break, primary flow impossible |
| **MAJOR** | Feature wrong / broken; painful workaround |
| **MINOR** | Copy, truncation, a11y, polish |
| **CHECK** | Ops / device / environment dependent |

### 0.2 Account matrix (prepare all before Day 1)

| Role | Use for | Notes |
|------|---------|-------|
| Guest | Soft auth | No coins spend / IAP / print submit |
| Designer (full) | Core product | Seed coins if AI tests needed |
| Designer (empty) | Empty states | No designs / 0 coins |
| Shop — active/verified | Shop dashboard | Nearest shops + quotes |
| Shop — suspended | Status UX | |
| Shop — needs_info | Docs UX | |
| Rider — approved/active | Go online / jobs | Prefer not suspended |
| Rider — pending | Gating | |
| Rider — suspended | Gating | |
| Multi-role (designer+shop and/or rider) | Mode switcher | |
| Disposable account | Delete-account test | One-time |

### 0.3 Devices (minimum)

| Class | Required |
|-------|----------|
| Small Android (~720×1600, ≤4GB RAM) | Yes |
| Mid Android | Yes |
| iPhone SE-class + large Dynamic Type | Yes (iOS track) |
| iPad 11″ or 13″ | Yes if tablet claimed |
| Arabic RTL on one phone | Yes |
| Airplane / offline pass | Yes |
| Low-memory editor + PNG sheet | Yes |

### 0.4 Suggested tracks

| Track | Suites | When |
|-------|--------|------|
| **Full acceptance** | S00–S24 | Release candidate |
| **Smoke (~2h)** | See Appendix E | Every build |
| **Designer-only** | S00–S10, S15–S17, S22–S24 | No print ops |
| **Print marketplace** | S00–S02, S11–S14, S18–S19 | Print release |
| **iOS store** | S00–S03, S04 smoke, S07, S08, S10, S15, S23 | ASC |
| **RTL** | S02 language + S16 full | Localization |

### 0.5 Global UX rules (every screen)

| ID | Rule |
|----|------|
| G-UX-01 | No crash / ANR / red Flutter error |
| G-UX-02 | Loader for network >300ms |
| G-UX-03 | No raw exceptions / stack / `PathNotFoundException` / `HttpException` in UI |
| G-UX-04 | Keyboard does not permanently hide primary CTA |
| G-UX-05 | Critical labels readable (not truncated into nonsense) |
| G-UX-06 | Primary targets ~48dp / 44pt |
| G-UX-07 | Interactive controls named for TalkBack/VoiceOver |
| G-UX-08 | Back predictable; unsaved editor work confirms |
| G-UX-09 | Arabic RTL mirrors; Arabic text not clipped |
| G-UX-10 | Dark theme + yellow accent readable |
| G-UX-11 | IBAN / national ID masked unless product requires full show |
| G-UX-12 | Guest → upgrade sheet (not silent 403) |
| G-UX-13 | Pull-to-refresh (where present) does not duplicate forever |
| G-UX-14 | Empty states explain next action |
| G-UX-15 | No demo placeholder name “Jonathan Saul” |

### 0.6 Feature inventory (coverage map)

| Area | Covered in |
|------|------------|
| Install / splash / session / force-update | S00 |
| Login / register / guest / social / logout / delete | S01 |
| Home / FAB / drawer / ads / featured / refresh | S02 |
| Profile / premium / coins / IAP | S03 |
| New design sizes | S04 |
| Editor core + layers + colour + pages | S05 |
| Editor Add panel (gallery, text, packs, API assets) | S06 |
| Online Assets (all 16 providers) | S07 |
| Editor AI FAB / commands / upscale / inpaint | S08 |
| Save / export / share / redesign round-trip | S09 |
| My Designs / folders / local / favorites | S10 |
| Online Designs / search designs | S11 |
| Remove background | S12 |
| QR | S13 |
| Contests | S14 |
| AI Studio hub (all tiles) | S15 |
| Print customer | S16 |
| Print shop | S17 |
| Print rider | S18 |
| Print notices / open-order dock / mode switch | S19 |
| Referrals | S20 |
| Deep links / App Links | S21 |
| Notifications / push | S22 |
| L10n / a11y / offline / tablet | S23 |
| Security / privacy | S24 |

---

# S00 — Install, launch, session, force update

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S00-01 | BLOCK | Fresh install cold start | Install → launch | Splash → Login or Home; no crash; blank ≤~3s preferred (note if longer) |
| S00-02 | BLOCK | Remember me ON | Login + remember → kill → relaunch | Same account + work mode restored |
| S00-03 | MAJOR | Remember me OFF | Login without remember → kill → relaunch | Must sign in again |
| S00-04 | BLOCK | Force-stop restore | Force-stop → relaunch | Session OK if remembered |
| S00-05 | MAJOR | Orientation lock | Rotate device | Stays portrait |
| S00-06 | MAJOR | System dark/light | Toggle | App readable |
| S00-07 | MAJOR | Permission prompts | Trigger location, notifications, photos, mic/camera if used | Deny still usable with messaging |
| S00-08 | BLOCK | Offline launch | Airplane → launch | No crash |
| S00-09 | MAJOR | Reconnect | Airplane off | Recovery without stuck spinner |
| S00-10 | MAJOR | Force-update gate | If server flags old build | Blocking screen + store CTA works |
| S00-11 | MINOR | Splash branding | Cold start | Brand/progress visible (not endless blank) |
| S00-12 | CHECK | First-run analytics | Launch | No crash if analytics blocked |

---

# S01 — Auth & account lifecycle

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S01-01 | BLOCK | Login empty | Submit empty | Client validation; no API |
| S01-02 | BLOCK | Login bad email | `notanemail` | Valid-email message |
| S01-03 | BLOCK | Login wrong password | Valid email + wrong pw | Friendly error; stay on Login |
| S01-04 | BLOCK | Login success | Designer credentials | Mode chooser **or** Designer Home |
| S01-05 | BLOCK | Continue as guest | Tap guest | Guest Home; gated spend |
| S01-06 | BLOCK | Guest Sign In | Home/drawer Sign In | Login **stays**; no bounce to Home |
| S01-07 | BLOCK | Guest Create account | Drawer / upgrade | Register or Guest Upgrade |
| S01-08 | BLOCK | Register validation | Empty / weak / invalid | Blocks; **translated** messages (no `err_msg_` keys) |
| S01-09 | BLOCK | Register success | New email + strong pw | Into app; editor works |
| S01-10 | BLOCK | Forgot password validation | Empty / invalid | Client only |
| S01-11 | MAJOR | Forgot password submit | Valid email | Success messaging (mail ops separate) |
| S01-12 | MAJOR | Google Sign-In | Tap Google | Success or clear cancel/error |
| S01-13 | MAJOR | Apple Sign-In | iOS Apple button | Success or clear unavailable |
| S01-14 | CHECK | Facebook Sign-In | If shown | Success or clear error |
| S01-15 | BLOCK | Password visibility | Toggle | Mask/unmask; a11y flips |
| S01-16 | MAJOR | Login a11y labels | TalkBack/VO | Email/password labelled |
| S01-17 | MINOR | Login orphan copy | Read screen | No confusing orphan under Guest |
| S01-18 | BLOCK | Logout full account | Profile/drawer | Login; token cleared |
| S01-19 | MAJOR | Logout guest | Drawer | Confirm if required; session cleared |
| S01-20 | BLOCK | Stale route 401 | If one API 401 but session valid | Do **not** force full logout |
| S01-21 | BLOCK | Real session expiry | Invalid token | Prompt + Login |
| S01-22 | BLOCK | Guest upgrade complete | Guest → create account | Full account; limits lifted |
| S01-23 | MAJOR | Complete profile | After social if prompted | Saves; continues |
| S01-24 | BLOCK | Change password | Profile → change | Re-login with new pw works |
| S01-25 | BLOCK | Delete account cancel | Start → cancel | Account remains |
| S01-26 | BLOCK | Delete account confirm | Disposable account | Account gone → Login |
| S01-27 | MAJOR | Register existing email | Already registered | Clear “sign in instead” path |
| S01-28 | MAJOR | Multi-role first login | Account with shop/rider | Mode chooser Design / Shop / Rider |

---

# S02 — Home, drawer, ads, featured, navigation

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S02-01 | BLOCK | Home quick actions | Designer Home | New Design, Online Designs, My Designs (or Sign In if guest), Tutorials, QR, Contest |
| S02-02 | BLOCK | AI Studio section | Scroll Home | Images, Designs, Videos (Coming soon), Upscale, Inpaint, Chat, Vision, Gallery, Remove BG, Get Inspired |
| S02-03 | BLOCK | Centre FAB | Tap FAB | Opens **Nearest shops**; a11y label present |
| S02-04 | BLOCK | Bottom nav | Home / Online / Contest / My Designs (or Sign In) | Correct screens; selection state |
| S02-05 | BLOCK | Drawer name | Open drawer | Real name / email / Guest — never Jonathan Saul |
| S02-06 | BLOCK | Drawer — catalog | Online Designs, My Designs, Favorites | Open correctly |
| S02-07 | BLOCK | Drawer — inbox | Notifications (badge if any) | List/empty; mark all read |
| S02-08 | BLOCK | Drawer — print | My print orders, Print chats | Open |
| S02-09 | BLOCK | Drawer — tools | QR, Remove BG, Coin Store, Premium | Open |
| S02-10 | BLOCK | Drawer — account | Settings, Help, Rate, About, Language, Sign in/Create/Log out | Correct targets; Settings ≠ Language unless intentional |
| S02-11 | BLOCK | Drawer — referral | Referral program | Opens referral |
| S02-12 | BLOCK | Drawer — switch mode | Multi-role account | Mode chooser / switch works |
| S02-13 | BLOCK | Language EN→AR | Switch Arabic | Full RTL; persists after kill |
| S02-14 | BLOCK | Language AR→System/EN | Switch back | LTR restored |
| S02-15 | MAJOR | Coin badge | Observe AI Studio chip | Loading then correct balance (not stuck wrong 0) |
| S02-16 | MAJOR | Featured designs | Home featured row | Thumbnails; tap opens detail/redesign path |
| S02-17 | MAJOR | Home banner ads | If ads configured | Loads or fails quietly; doesn’t cover nav |
| S02-18 | MAJOR | Pull to refresh | Pull Home | Featured + ads refresh; no crash |
| S02-19 | MAJOR | Tutorials | Tap Tutorials | External URL/player; back OK |
| S02-20 | BLOCK | Back to designer | From Shop/Rider | Designer Home |
| S02-21 | MAJOR | iPad Home | iPad | Banner/tiles/icons sized; no overflow |
| S02-22 | MINOR | Get Inspired tile | Tap | Opens intended inspiration/catalog path |

---

# S03 — Profile, Premium, Coins, IAP

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S03-01 | BLOCK | Profile view | Open Profile | Name, email, plan, photo, change password, logout, delete |
| S03-02 | MAJOR | Edit username | Change → save | Persists |
| S03-03 | MAJOR | Edit photo | Pick image | Updates or clear error |
| S03-04 | MAJOR | Print reputation card | Non-guest with print history | Card renders or hidden cleanly |
| S03-05 | MAJOR | Premium plans | Open Premium | Real plans+prices **or** honest unavailable; no fake Subscribe-only Free without explanation |
| S03-06 | CHECK | Subscribe sandbox | Sandbox purchase/cancel | Clean complete or cancel |
| S03-07 | BLOCK | Coin Store guest | Open as guest | Upgrade; no buy |
| S03-08 | BLOCK | Coin Store signed-in | Open | Server balance; priced packs; Transactions |
| S03-09 | MAJOR | Transactions UI | Open list | Human type + localised time (not raw `grant` + raw UTC only) |
| S03-10 | MAJOR | Coin copy | Read blurb | Matches product (BG free vs AI paid) |
| S03-11 | CHECK | Buy pack sandbox | Purchase | Balance up only after server verify |
| S03-12 | BLOCK | Insufficient coins | Paid AI at 0 | Sheet → store; no crash |
| S03-13 | MAJOR | Wallet after auth | Login/logout | Balance resets/syncs correctly |

---

# S04 — New Design (size picker)

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S04-01 | BLOCK | Preset list | Home → New Design | Presets visible |
| S04-02 | BLOCK | Search presets | Search “story” etc. | Filters correctly |
| S04-03 | BLOCK | Open preset | Tap preset | Editor at that size |
| S04-04 | BLOCK | Custom size | Enter W×H → open | Editor matches |
| S04-05 | MAJOR | Clamp invalid | `0` / `99999` | Consistent clamp; preview = fields |
| S04-06 | MAJOR | Unit display | Inspect units | px clear |
| S04-07 | MINOR | Empty search | Nonsense query | Empty state |

---

# S05 — Editor core (canvas, layers, chrome)

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S05-01 | BLOCK | Editor opens | From preset | Canvas + toolbars; no crash |
| S05-02 | BLOCK | Undo / Redo | Add → Undo → Redo | State correct; buttons enable/disable |
| S05-03 | BLOCK | Layers panel | Open Layers | List; lock; hide; reorder; select all |
| S05-04 | BLOCK | Align / arrange | Align sheet | Layers move as labelled |
| S05-05 | BLOCK | Pages strip | Add / duplicate / switch page | Independent content |
| S05-06 | BLOCK | Hex colour RRGGBBAA | Enter `#2196F3FF` | Solid blue (not near-transparent) |
| S05-07 | MAJOR | Colour modes | Picker / Wheel / Swatch / transparency / recent | Each usable; close labelled |
| S05-08 | BLOCK | Close unsaved | Back with edits | Confirm Cancel/OK |
| S05-09 | MAJOR | Close dialog a11y/l10n | Inspect | Both buttons accessible; localised |
| S05-10 | MAJOR | Zoom | Zoom in/out | Labels readable; canvas updates |
| S05-11 | MAJOR | Resize paper panel | Open + keyboard | Usable; clamps |
| S05-12 | MAJOR | Transparent BG toggle | Toggle | Canvas shows transparency correctly |
| S05-13 | BLOCK | Select layer handles | Tap layer | Transform handles; drag resize/move |
| S05-14 | MAJOR | Lock layer | Lock → try edit | Blocked until unlock |
| S05-15 | MAJOR | Hide layer | Hide | Invisible; show restores |
| S05-16 | MAJOR | Duplicate layer | Duplicate | Copy present |
| S05-17 | MAJOR | Delete layer | Delete | Removed; Undo restores |
| S05-18 | MAJOR | Layer opacity | Slider | Visible change |
| S05-19 | MAJOR | Layer border / shadow | Apply | Visible; Undo works |
| S05-20 | MAJOR | Image tint / tune / filter | On photo layer | Effects apply; Undo works |
| S05-21 | MAJOR | Crop & rotate layer | Crop tool | Crop/flip/rotate/aspect; applies |
| S05-22 | MAJOR | Perspective warp | Warp tool | Completes or clear fail |
| S05-23 | MAJOR | Curved text | Convert text → curve | Curve editable; content sheet works |
| S05-24 | MINOR | Coming soon stubs | Comment / Component / Timings if shown | Toast only; no fake success |
| S05-25 | MAJOR | Contextual toolbars | Select text vs image | Correct tools for type |
| S05-26 | MAJOR | Floating quick bar | Select layer | Quick actions work |
| S05-27 | MAJOR | Layer context menu | Long-press/menu | Expected actions |
| S05-28 | BLOCK | Print entry | PRINT MY DESIGN | Opens print settings (signed-in) / gate (guest) |
| S05-29 | MAJOR | Multipage + AI/tools | Edit page 2 | Does not corrupt page 1 |
| S05-30 | MAJOR | Low-RAM stability | Heavy session on 4GB | No silent kill (note if LMKD) |

---

# S06 — Editor Add panel & asset libraries

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S06-01 | BLOCK | Add panel opens | Open Add | Grid: Gallery Pic, Add Text, Design Pack, Online Assets, API types |
| S06-02 | BLOCK | Gallery Pic | Pick device image | Layer with handles |
| S06-03 | BLOCK | Add Text | Type → Add to design | Layer #1; keyboard UX OK |
| S06-04 | MAJOR | Text discard | Back without add | Confirm or keep — no silent loss |
| S06-05 | BLOCK | Fonts Arabic/English | Fonts sheet | Arabic + English API fonts apply |
| S06-06 | BLOCK | My fonts / Import | Import TTF/OTF | Appears under My fonts; applies; survives reopen |
| S06-07 | MAJOR | Google fonts fallback | Pick Google font | Applies |
| S06-08 | BLOCK | Design Pack tabs | Borders / Patterns / Shapes / Special text / Emoji | Each adds element |
| S06-09 | MAJOR | Design Pack naming | Inspect names | Prefer human names; sort sensible |
| S06-10 | BLOCK | Shapes (API) | Open Shapes | Loads; insert; Undo |
| S06-11 | MAJOR | Shape contrast/a11y | Inspect tiles | Readable; labelled |
| S06-12 | MAJOR | Guest shape interact | Guest insert | Shape OK; no false coin upsell for free insert |
| S06-13 | BLOCK | Logos | Open Logos | Categories; insert |
| S06-14 | BLOCK | PNG Images (low RAM) | Open PNG sheet on 4GB | **No process kill**; thumbs; insert |
| S06-15 | MAJOR | Online Pic (API type) | Open Online Pic | Categories; insert |
| S06-16 | MAJOR | Lottie (API type) | Open Lottie if listed | Preview animates; layer works — not empty box |
| S06-17 | MAJOR | Other API asset types | Any extra types from meta | Open + insert or clear empty |
| S06-18 | MAJOR | Asset search | Search in sheet | Filters; empty state |
| S06-19 | MAJOR | Grid/list toggle | Toggle view | Both work |
| S06-20 | MINOR | Tile labels | Inspect `Ai_images` etc. | Human labels preferred |

---

# S07 — Online Assets (all providers)

Open **Add → Online Assets**. For each provider: open → browse/search → place one item → Undo.

| ID | Sev | Provider | Expected |
|----|-----|----------|----------|
| S07-01 | BLOCK | Unsplash | Search + place; download ping OK |
| S07-02 | MAJOR | Pexels | Search/curated + place |
| S07-03 | MAJOR | Pixabay | Search + place |
| S07-04 | MAJOR | Iconify | Search icons + place SVG |
| S07-05 | MAJOR | Art Institute (Artic) | Browse + place |
| S07-06 | MAJOR | Met Museum | Browse + place |
| S07-07 | MAJOR | Colormind | Palette → apply usable |
| S07-08 | MAJOR | COLOURlovers | Browse or clear fallback if blocked |
| S07-09 | MINOR | DummyImage | Generates placeholder image |
| S07-10 | MAJOR | EmojiHub | Emoji → text layer |
| S07-11 | MAJOR | Icon Horse | Place icon |
| S07-12 | MAJOR | Icons8 | Place icon/image |
| S07-13 | MAJOR | Lottie library | Animation plays on canvas |
| S07-14 | MAJOR | Lordicon | Lottie places/plays |
| S07-15 | MAJOR | PHP Noise | Noise/pattern places |
| S07-16 | MAJOR | Category sheet UX | Titles/subtitles localised; back works |
| S07-17 | MAJOR | Offline provider | Airplane → open provider | Clear error |
| S07-18 | MINOR | Provider copy | No “no API key” geek text in user UI |

---

# S08 — Editor AI (in-editor)

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S08-01 | BLOCK | AI FAB visible | In editor | Draggable FAB / command bar |
| S08-02 | BLOCK | Guest AI | Send as guest | Upgrade; no spend |
| S08-03 | BLOCK | Text commands mode | Send example text command | Layers change; Undo works |
| S08-04 | BLOCK | Generate editable design | Prompt banner/poster | Multi-layer editable result or clean fail |
| S08-05 | MAJOR | Generate sticker | Mode sticker | Sticker layer added |
| S08-06 | MAJOR | Replace background | Mode replace BG | Background replaced |
| S08-07 | BLOCK | Upscale on layer | Image layer → Upscale 2×/4× | Raster replaced; 1 undo; coins charged |
| S08-08 | BLOCK | Inpaint on layer | Mask + prompt | Region edited; coins charged |
| S08-09 | MAJOR | Blocked layer types | Upscale on curved text / border frame | Clear block message |
| S08-10 | MAJOR | Examples / info | Tap info | Examples shown |
| S08-11 | MAJOR | Move FAB | Drag bar | Remembers position reasonably |
| S08-12 | BLOCK | Insufficient coins mid-AI | 0 coins | 402 sheet → store |

---

# S09 — Save, export, share, redesign round-trip

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S09-01 | BLOCK | Save destination sheet | Save | Gallery / Workspace / Share options |
| S09-02 | BLOCK | Save to gallery PNG | Gallery | File in Pictures/Musamimuk or Photos |
| S09-03 | MAJOR | Export JPG/PDF if offered | Choose type | Correct file type |
| S09-04 | BLOCK | Workspace Public | Save public | Toast success; My Designs Public |
| S09-05 | BLOCK | Workspace Private | Save private | My Designs Private only |
| S09-06 | BLOCK | Guest workspace | Guest save cloud | Upgrade sheet |
| S09-07 | BLOCK | Share design | Share | System sheet; payload OK |
| S09-08 | BLOCK | Redesign own private | My Designs → Redesign | Editor restores layers/history |
| S09-09 | BLOCK | Redesign own public | Same | Opens |
| S09-10 | BLOCK | Shape colour round-trip | Tint shape → save → redesign | Colour restored |
| S09-11 | MAJOR | Multipage round-trip | 2 pages → save → redesign | Pages restored |
| S09-12 | MAJOR | Success sheet actions | After save | Continue / view design CTAs work |
| S09-13 | MAJOR | Update existing design | Edit saved → save again | Updates same id |

---

# S10 — My Designs, folders, local, favorites

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S10-01 | BLOCK | Tabs | Public / Private / Local | Switch correctly |
| S10-02 | BLOCK | Ownership | Designer A | Only A’s designs |
| S10-03 | BLOCK | Open redesign | Own card → Redesign | Editor opens (no silent close) |
| S10-04 | BLOCK | Delete confirm | Delete → OK | Removed |
| S10-05 | MAJOR | Delete cancel | Cancel | Remains |
| S10-06 | MAJOR | Card hit area | Tap caption vs thumb | Reliable |
| S10-07 | MAJOR | Overflow menu | Icon | Opens menu; label accurate |
| S10-08 | MAJOR | Folders CRUD | Create/rename/delete | Works |
| S10-09 | MAJOR | Move to folder | Move design | Membership updates |
| S10-10 | MAJOR | Local drafts | Local tab | Opens; **no path exception text** |
| S10-11 | MAJOR | Delete local | Delete local draft | Removed |
| S10-12 | BLOCK | Favorite add | Online → Favorite | Favorites shows thumb+name |
| S10-13 | BLOCK | Unfavorite | Unfavorite | Removes; never posts `id=0` |
| S10-14 | MAJOR | Favorite state sync | Reopen detail | Shows Unfavorite if favorited |
| S10-15 | MAJOR | Search My Designs | If search present | Filters |
| S10-16 | MAJOR | Date labels | Inspect dates | Localised readable |

---

# S11 — Online Designs & global search

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S11-01 | BLOCK | Catalog load | Open Online Designs | Rows/categories + thumbs |
| S11-02 | MAJOR | Feeds / chips | For you / category chips | Switch content |
| S11-03 | MAJOR | Search hit | Known term | Matches |
| S11-04 | MAJOR | Search miss | Gibberish | Empty state (not unrelated dead cards) |
| S11-05 | BLOCK | Detail sheet | Open item | Redesign / Favorite / Download / Share as applicable |
| S11-06 | BLOCK | Redesign guest | Guest redesign | Upgrade |
| S11-07 | BLOCK | Redesign user | Signed-in | Clone/edit opens |
| S11-08 | MAJOR | Download track | Download if shown | Feedback; count optional |
| S11-09 | MAJOR | Search screen | Open Search Designs (`screen_17`) | Search online templates |
| S11-10 | MINOR | Truncation | Hints/chips | Acceptable ellipsis |
| S11-11 | MAJOR | Public only | Spot-check | No other users’ private designs |

---

# S12 — Remove Background

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S12-01 | BLOCK | Entry points | Home AI / Drawer / Editor | Same feature reachable |
| S12-02 | BLOCK | Pick image | Pick photo | Original preview |
| S12-03 | BLOCK | Guest process | Run as guest | Upgrade; copy says free feature (not buy coins) |
| S12-04 | BLOCK | Signed-in process | Run | Result; **0 coins**; save/share |
| S12-05 | MAJOR | Settings | Settings screen if any | Options persist |
| S12-06 | MAJOR | Hard image | Complex cutout | Result acceptable or clear fail |
| S12-07 | BLOCK | Editor layer BG remove | On canvas layer | Replaces layer; balance unchanged |

---

# S13 — QR generator

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S13-01 | BLOCK | Empty generate | Generate empty | Validation |
| S13-02 | BLOCK | URL QR | URL → Generate | Correct preview |
| S13-03 | BLOCK | Save gallery | Save | File saved |
| S13-04 | MAJOR | Templates | Tap template | Applies style |
| S13-05 | MAJOR | Types | Inspect types | Matches listing or document URL-only |
| S13-06 | MAJOR | Insert into design | If flow exists | QR becomes layer |
| S13-07 | MINOR | Copy/a11y | Subtitle + tiles | Grammar; labels |

---

# S14 — Contests

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S14-01 | BLOCK | List + filters | Contests | All/Live/Upcoming/Ended/Completed; empty OK |
| S14-02 | BLOCK | Detail | Open contest | Prize+currency; rules; CTA |
| S14-03 | BLOCK | Feed | Contest Feed | List/empty |
| S14-04 | MAJOR | Gallery | Gallery | Works |
| S14-05 | MAJOR | Winners | Winners | Prize currency shown |
| S14-06 | MAJOR | My submissions | Open | List/empty |
| S14-07 | BLOCK | Submit signed-in | Submit eligible | Success or clear eligibility error |
| S14-08 | BLOCK | Submit guest | Attempt | Sign-in/upgrade |
| S14-09 | MAJOR | Like / social | Like if present | Auth gated |
| S14-10 | MAJOR | Share submission | Share | Link opens feed (S21) |

---

# S15 — AI Studio (Home hub)

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S15-01 | BLOCK | All tiles open | Tap each tile | Screen opens; Videos = Coming soon |
| S15-02 | BLOCK | Guest generate | Any generate | Upgrade; no API spend |
| S15-03 | BLOCK | Generate Images | Prompt → generate | Image; coins match label |
| S15-04 | BLOCK | Generate Designs | Prompt + size | Editable design path |
| S15-05 | BLOCK | AI Chat | Send message | Reply; coins deducted; badge updates |
| S15-06 | MAJOR | AI Vision | Photo + question | Answer; coins |
| S15-07 | MAJOR | Upscale tool | Pick → 2×/4× | Result → editor |
| S15-08 | MAJOR | Inpaint tool | Mask + prompt | Result → editor |
| S15-09 | MAJOR | AI Gallery | Open | AI outputs (not wrongly only My Designs) |
| S15-10 | MAJOR | Empty prompt | Generate empty | Validation message |
| S15-11 | MAJOR | Cost label consistency | Compare tiles | Coins shown consistently |
| S15-12 | MINOR | “Powered by” copy | Read footers | Accurate |
| S15-13 | MAJOR | Get Inspired | Tap | Opens intended content |
| S15-14 | BLOCK | Remove BG from hub | Tile | Same as S12 |

---

# S16 — Print — Customer (Designer)

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S16-01 | BLOCK | Nearest shops | FAB | List within ~25km; filters Open now / Most trusted / Fastest / Price / Distance |
| S16-02 | MAJOR | Sort/filter combo | Toggle combinations | List reorders; empty state if none |
| S16-03 | MAJOR | Distances | Inspect | Real km; no bogus 0.0 for missing coords ranking first without reason |
| S16-04 | MAJOR | Search shops | Search field | Filters names |
| S16-05 | BLOCK | Shop profile | Open | Name, services/tags, verified, hours, CTA |
| S16-06 | MAJOR | CTA label | Request button | Matches action (order vs misleading Chat) |
| S16-07 | BLOCK | Print settings | From editor | Size, qty (±10), paper gsm, sides, ink, finishing, fulfilment |
| S16-08 | MAJOR | Summary line | Change options | Live summary updates |
| S16-09 | MAJOR | Delivery validation | Deliver without address | Blocks; Find shops visible with keyboard |
| S16-10 | MAJOR | Location picker | Pick map/address | Lat/lng set |
| S16-11 | BLOCK | Find shops w/ specs | Carry ticket | Specs preserved on list/profile |
| S16-12 | BLOCK | Create test order | Ops window submit | Order in My print orders |
| S16-13 | BLOCK | My print orders tabs | Active/Completed | Empty/list OK |
| S16-14 | BLOCK | Tracking | Open real order | Status; **no** endless 404 poll |
| S16-15 | MAJOR | Notice → order | Tap notice | Correct order id |
| S16-16 | MAJOR | Print chats list | Open | Empty/threads |
| S16-17 | BLOCK | Chat send | Message on test order | Both sides see it |
| S16-18 | MAJOR | Quote accept/decline | On quote | Works |
| S16-19 | CHECK | Pay quote sandbox | Pay | Checkout OK |
| S16-20 | MAJOR | Change request | Create/cancel/pay CR | States correct |
| S16-21 | MAJOR | Shop CR accept/reject | As shop on CR | Works |
| S16-22 | MAJOR | Review sheet | After complete | Submit review |
| S16-23 | MAJOR | Dispute sheet | Open dispute | Submit/reply paths |
| S16-24 | MAJOR | Hours/services display | Profile | Readable |
| S16-25 | MAJOR | Reputation | Stars/orders | Sensible pluralisation |

---

# S17 — Print — Shop owner

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S17-01 | BLOCK | Mode chooser | Shop login | Design app / Print shop |
| S17-02 | BLOCK | Dashboard tabs | Home / Orders / Chat / Earnings / Profile | All render |
| S17-03 | MAJOR | Suspended / needs_info | Those accounts | Status card + Upload docs / Edit / Back to designer |
| S17-04 | BLOCK | Orders list/detail | Open order | Detail actions |
| S17-05 | BLOCK | Send quote | Quote test order | Customer receives |
| S17-06 | MAJOR | Advance / next actions | Use next-action buttons | State machine advances |
| S17-07 | MAJOR | Request rider | When available | Creates delivery request |
| S17-08 | MAJOR | Verify pickup | Flow | Completes |
| S17-09 | MAJOR | Shop chat | Message | Works |
| S17-10 | MAJOR | Earnings | Open | Totals readable |
| S17-11 | MAJOR | Edit profile | Change fields + lat/lng | Saves |
| S17-12 | MAJOR | Portfolio images | Profile portfolio | Images — no raw 404 exception strings |
| S17-13 | MAJOR | Upload/replace docs | KYC docs | Success/validation |
| S17-14 | BLOCK | Back to designer | | Designer Home |
| S17-15 | MAJOR | Shop register wizard | New shop KYC steps | Step rail; validation; submit |
| S17-16 | MAJOR | Required vs optional docs | Inspect badges | Clear |
| S17-17 | MAJOR | Hours & services edit | If editable | Saves |
| S17-18 | CHECK | Stripe Connect onboarding | If shown | Sandbox only |

---

# S18 — Print — Rider

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S18-01 | BLOCK | Mode chooser | Rider login | Design / Print rider |
| S18-02 | BLOCK | Tabs | Home / Jobs / Online / Earnings / Profile | Render |
| S18-03 | BLOCK | Go online | Approved rider | Toggle works; persists |
| S18-04 | MAJOR | Jobs list | Open Jobs | Accept/decline |
| S18-05 | MAJOR | Delivery confirm / OTP | Assigned job | Completes |
| S18-06 | MAJOR | Pending/suspended | Those seeds | Clear gated UI |
| S18-07 | MAJOR | PII masking | Profile IBAN/ID | Masked or justified |
| S18-08 | MAJOR | Edit profile | Vehicle/plate/iban/district | Saves |
| S18-09 | MAJOR | Upload docs | | Success/validation |
| S18-10 | MAJOR | Earnings | | Readable |
| S18-11 | BLOCK | Back to designer / Switch mode | | Works |
| S18-12 | MAJOR | Rider register wizard | New rider | Steps + submit |
| S18-13 | MAJOR | Level / stats | Home | Display OK |

---

# S19 — Print chrome (notices, dock, live, mode)

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S19-01 | BLOCK | Print notices | Open notices | List/empty; tap opens correct target |
| S19-02 | MAJOR | Open-order dock | With open order | Dock visible; tap → tracking/chat |
| S19-03 | MAJOR | Multiple open orders | +N more | Overflow messaging |
| S19-04 | BLOCK | Mode switch mid-session | Switch Designer↔Shop↔Rider | State preserved reasonably |
| S19-05 | MAJOR | Live updates | Keep order open | Status updates without refresh if Reverb on |
| S19-06 | MAJOR | Guest print dock | Guest | No erroneous shop dock |

---

# S20 — Referrals / influencer

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S20-01 | MAJOR | Referral screen | Open | Terms + labelled fields |
| S20-02 | MINOR | Copy | Read | Grammar (“1 day”) |
| S20-03 | CHECK | Apply IBAN | Ops window | Validation + result |
| S20-04 | MAJOR | Invite link logged out | `musamimuk://invite/CODE` | Register; code retained |
| S20-05 | MAJOR | Invite while logged in | Same link | Sensible message / home |

---

# S21 — Deep links & App Links

Warm + cold start for BLOCK cases.

| ID | Sev | URI | Expected |
|----|-----|-----|----------|
| S21-01 | BLOCK | `musamimuk://open/about` | About/Help; no red error |
| S21-02 | BLOCK | `musamimuk://open/qr` | QR |
| S21-03 | BLOCK | `musamimuk://open/my-designs` | My Designs; single task |
| S21-04 | BLOCK | `musamimuk://open/new-design` | New Design |
| S21-05 | BLOCK | `musamimuk://open/remove-background` | Remove BG |
| S21-06 | BLOCK | `musamimuk://open/online-designs` | Online Designs |
| S21-07 | MAJOR | `musamimuk://open/design/{id}` | Editor for id |
| S21-08 | MAJOR | `musamimuk://contest/{id}` | Contest detail |
| S21-09 | MAJOR | `musamimuk://share/{sid}` | Feed focus |
| S21-10 | MAJOR | `musamimuk://invite/{code}` | Invite flow |
| S21-11 | BLOCK | Cold start about | Force-stop → link | No element-tree crash |
| S21-12 | MAJOR | Auth resume | my-designs logged out | Login then destination |
| S21-13 | MAJOR | HTTPS `/open/qr` | App Link | In-app if verified; else note Chrome |
| S21-14 | MAJOR | HTTPS `/open/online-designs` | | Same |
| S21-15 | MAJOR | HTTPS `/contest/{id}` | | Contest |
| S21-16 | MAJOR | HTTPS `/invite/{code}` | | Invite |
| S21-17 | CHECK | `musamimuk.app` host | If DNS live | Same as hstgr host |

---

# S22 — Notifications & push

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S22-01 | BLOCK | In-app inbox | Open Notifications | List/empty; mark all read |
| S22-02 | MAJOR | Tap notification item | Tap row | Routes to relevant screen |
| S22-03 | MAJOR | Badge | New item | Badge updates |
| S22-04 | CHECK | FCM/APNs push | If configured | Background tap opens app |
| S22-05 | MAJOR | No-FCM mode | If FCM off | In-app still works; no crash |
| S22-06 | MAJOR | Permission deny | Deny notifications | App usable |

---

# S23 — Localization, a11y, offline, tablet, resilience

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S23-01 | BLOCK | Full Arabic smoke | AR: Home, Editor, Online, Profile, Shops, AI | RTL; no raw keys |
| S23-02 | MAJOR | Large text | Max font | CTAs reachable |
| S23-03 | MAJOR | TalkBack/VO smoke | Login + Home + one edit | Controls announced |
| S23-04 | BLOCK | Offline Online Designs | Airplane | Clear error |
| S23-05 | BLOCK | Offline new editor | Airplane | Local editor opens |
| S23-06 | MAJOR | Offline AI/print | Airplane | Clear errors |
| S23-07 | MAJOR | Reconnect timeout | After offline | Recovery; optional Retry |
| S23-08 | MAJOR | Slow network | Throttle | Loaders; timeout message |
| S23-09 | MAJOR | Missing server assets | Fonts 404 | Placeholder — no exception string |
| S23-10 | MAJOR | Rate App | Open Play/App Store | Opens or error shown |
| S23-11 | MAJOR | Help vs About | Both | Distinct useful content or documented sameness |
| S23-12 | MAJOR | iPad editor | iPad | Toolbars usable; no overflow |
| S23-13 | MAJOR | iPad Home | | Tiles/banner OK |
| S23-14 | CHECK | Foldables | If available | No broken layout |

---

# S24 — Security & privacy smoke

| ID | Sev | Title | Steps | Expected |
|----|-----|-------|-------|----------|
| S24-01 | BLOCK | No token in UI | Inspect | Bearer never shown |
| S24-02 | BLOCK | Logout clears API access | Call gated screen | Login required |
| S24-03 | MAJOR | Guest cannot IAP/AI spend | Attempt | Blocked |
| S24-04 | MAJOR | Private isolation | Other user | Cannot see/redesign private |
| S24-05 | MAJOR | Shop/Rider PII | Profiles | Mask sensitive |
| S24-06 | MAJOR | Screenshots of PII | QA evidence | Redact IBAN/ID in tickets |
| S24-07 | CHECK | Proxy hosts | Optional | Only expected API hosts |
| S24-08 | MAJOR | No secrets in app UI/logs | Spot-check logcat | No API keys |

---

# Appendix A — Run sheet header

```
Run ID:        QA-YYYYMMDD-<device>
Build:         x.y.z+n (debug|release)
Platform:      Android | iOS
Device:        model / OS / resolution / RAM
Locale:        EN | AR | System
Tester:
Start / End:
Accounts:      roles only
Network:       Wi-Fi | cellular | offline mix
Totals:        BLOCK __/__  MAJOR __/__  MINOR __/__  CHECK __/__
Overall:       PASS | FAIL | BLOCKED
```

# Appendix B — Bug template

```
Case ID:
Sev: BLOCK | MAJOR | MINOR
Title:
Build / device / OS / locale / role:
Steps:
Expected:
Actual:
Screenshot/video:
Logs (crash):
Repro: 1/1 | intermittent
```

# Appendix C — Ops-only / careful

- Live Stripe charges / live IAP  
- Real bank payouts / Connect onboarding  
- Mass push to production users  
- Destructive delete on shared demo accounts  

# Appendix D — Related docs

| Doc | Topic |
|-----|-------|
| `memory.md` | Architecture map |
| `TODO.md` | Known stubs |
| `docs/DEEP_LINKS.md` | Link matrix |
| `docs/editor_ai.md` | Editor AI commands |
| `docs/REMOVE_BACKGROUND_GUIDE.md` | BG removal |
| `docs/PUSH_AND_FCM.md` | Push modes |
| `docs/APP_STORE_REVIEW_NOTES.md` | ASC demo path |
| `docs/FEATURE_UPGRADE_PROMPT.md` | Guest upgrade |

# Appendix E — Smoke subset (~2 hours)

S00-01, S00-02, S01-04, S01-05, S01-06, S02-01, S02-03, S02-05, S02-13,  
S03-08, S04-01, S05-01, S05-02, S05-06, S05-08, S06-03, S06-08, S06-14, S07-01,  
S08-03, S09-04, S09-08, S10-02, S10-12, S11-01, S12-04, S13-02, S14-01,  
S15-03, S15-05, S16-01, S16-07, S17-02, S18-02, S19-02, S21-01, S21-11, S22-01, S23-01.

# Appendix F — Sign-off

| Role | Name | Date | Result |
|------|------|------|--------|
| QA lead | | | PASS/FAIL |
| Product | | | |
| Engineering | | | |

---

*End of Master QA Test Plan v2.0 — complete feature coverage.*
