# App Store Review — Notes field (paste into ASC)

**Where:** App Store Connect → Musamimuk → App Review Information → **Notes**  
**Also fill:** Contact phone `+966576359762`, email `Fahadgallery26@gmail.com`, and the **Demo Account** username/password fields with the credentials below.  
**Attach:** Screen recording (physical iPhone, latest iOS) — see shot list at bottom. Upload via Notes attachment / reply in Resolution Center if ASC asks for a file.

Replace the `<<<...>>>` placeholders before submitting.

---

## PASTE START

### Demo account (also enter in Demo Account fields)

- Email: <<<REVIEWER_DEMO_EMAIL>>>
- Password: <<<REVIEWER_DEMO_PASSWORD>>>
- Sign in with Apple is also available from the Login screen (no Google/Facebook required for review).
- Guest mode: Home → continue as guest (editor/templates only; purchases disabled).

If the demo password was rotated, contact: Fahadgallery26@gmail.com / +966576359762.

---

### 1) Screen recording

A screen recording captured on a physical iPhone running the latest iOS is attached / will be provided in Resolution Center. It shows:

1. Cold launch → splash → Login  
2. Register (or Sign in with the demo account above)  
3. Home → open canvas editor → add text / image → save to My Designs  
4. Browse Online Designs / templates → open one → redesign  
5. AI Studio or background removal (uses welcome coins on the demo account)  
6. Coin Store / Musamimuk Pro paywall (Sandbox IAP — do not complete a real charge)  
7. Profile → Delete account (confirms deletion / sign-out flow)

UGC: public designs appear in Online Designs / contests. To report inappropriate content during review, use **About Us / support** email `Fahadgallery26@gmail.com` with the design id or screenshot; moderation is handled by our ops team. Users can keep designs **Private** so they are not shown publicly.

---

### 2) Purpose and target audience

**Musamimuk (مصممك)** is a free, phone-first AI photo editor and design maker.

**Problem:** People need professional social/product graphics on mobile, with good Arabic typography and cultural templates, without desktop tools or hiring a designer.

**Value:** One app to design on a canvas (text, shapes, stickers, photos), remove backgrounds, generate QR codes, browse/redesign templates, save designs (public or private), join design contests, and use AI Studio (image generation, editable designs, chat, vision). Optional Musamimuk Coins (IAP) power AI features; Musamimuk Pro unlocks premium access.

**Audience:** Social creators, small shops, freelancers, students, and everyday users — especially Arabic + English bilingual creators in the Middle East and globally. Not an enterprise design suite.

---

### 3) Setup and main feature instructions

**No special setup files required.** Use the demo account above on a device with network access.

| Goal | Steps |
|------|--------|
| Login | Launch → Login → email/password (demo) **or** Sign in with Apple |
| Register | Login → Create account → email + password |
| Editor | Home → New design / template → edit canvas → Save |
| My Designs | Bottom nav / Home → My Designs → open or continue editing |
| Templates | Online Designs → pick template → Redesign |
| BG remove | Editor or dedicated remove-background entry → pick photo → process |
| QR | QR tool from home/tools → enter data → insert into design |
| Contests | Contests → open active contest → submit a design from My Designs |
| Coins / Pro | Profile or coin chip → Coin Store / Pro (purchases disabled on iOS builds) |
| Print (optional) | Print mode → browse shops (maps may need location permission; card pay disabled on iOS) |
| Account deletion | Profile → **Delete account** → confirm |

Contact for review help: Fahadgallery26@gmail.com · +966576359762  
Privacy policy: <<<PRIVACY_POLICY_HTTPS_URL>>>  
Support / marketing site: https://musamimuk.com/

---

### 4) External services / platforms (core)

| Service | Role |
|---------|------|
| Musamimuk Laravel API (Hostinger VPS) | Auth, designs, wallet, contests, AI proxy, print |
| Firebase (Auth helpers / FCM / Analytics as configured) | Push and project services |
| Sign in with Apple | Account authentication |
| Email/password auth via our API | Account authentication |
| Google Maps / Places (when key configured) | Print shop / rider location & KYC maps |
| OpenAI / ChatGPT (server-side) | AI Studio + editor AI commands |
| Background-removal providers (server-side) | AI cutouts |
| Unsplash / Pexels / Pixabay (and related asset APIs) | Stock imagery in Online Assets |
| Apple In-App Purchase | Coin packs (consumable) — currently disabled in the iOS binary |
| RevenueCat | Musamimuk Pro subscriptions (`musamimuk_pro`) — currently disabled in the iOS binary |
| Stripe Connect (print earnings, where enabled) | Print shop/rider payouts — not required for design review |

StoreKit products should be submitted with the app (coins + Pro). Reviewer can open the paywall; use Sandbox.

### IAP checklist before resubmit (Guideline 2.1b)

- [ ] **Business → Paid Apps Agreement** accepted by Account Holder (ASC → Business).
- [ ] Consumable coin products live in ASC for `com.musamimuk.ios.app`: `coins_50`, `coins_120`, `coins_500` (Ready to Submit / Approved).
- [ ] Subscription / non-consumable Pro products: `lifetime`, `pro_yearly`, `pro_monthly` (Cleared for Sale + pricing).
- [ ] Products attached in **RevenueCat** to offerings (current Pro offering + `coins` offering) with App Store product IDs matching ASC.
- [ ] Sandbox tester can complete Subscribe + Buy coins without an error toast.
- [ ] Rate App never mentions Google Play on iOS (native review / App Store only).

---

### 5) Regional differences

The app functions **consistently across all regions** for core design, templates, AI, wallet, and contests. UI is localized in **English and Arabic**. Print/delivery features may surface Saudi Arabia–biased map defaults and local print partners when that module is enabled; they are optional and not required to evaluate the design editor. Content catalogs are the same globally unless a contest is time-limited.

---

### 6) Regulated industry / protected material

Musamimuk is a **consumer creative/design app**, not a highly regulated industry product (not banking, healthcare, gambling, or government ID verification as a primary product).

- User designs are UGC; users choose public vs private.  
- Stock photos come from licensed provider APIs (Unsplash/Pexels/Pixabay, etc.) under their respective terms.  
- Islamic/cultural templates are original or licensed catalog assets managed by our team — not scraped third-party brand IP.  
- We do not claim affiliation with Apple, OpenAI, or stock providers beyond normal API/SDK use.  
- No additional professional licenses are required to review the app. For content concerns, contact Fahadgallery26@gmail.com.

---

### Account types for review

1. **Registered user (demo)** — full editor, My Designs, AI (coins), contests, Profile/Delete account.  
2. **Guest** — try editor without purchase.  
3. **Sign in with Apple** — same as registered.  
4. Print shop / rider roles are optional KYC flows; not required for Graphics & Design review of the editor.

## PASTE END

---

## Screen recording shot list (do this on a physical iPhone)

Record in one continuous take (~2–4 min), portrait, latest iOS:

1. Kill app → launch from Home Screen  
2. Login with demo account (show keyboard email/password)  
3. Home → New Design → add text + image → Save  
4. My Designs → open saved design  
5. Online Designs → open a public template  
6. Open Coin Store briefly (show IAP products)  
7. Profile → Delete account → confirm dialog (you can cancel if you need the demo account preserved; otherwise recreate demo after)  

**Tip:** Keep a second reviewer account if you demonstrate full deletion.  
Upload the `.mp4` in Resolution Center / App Review Information as ASC allows.

---

## Before resubmit checklist

- [ ] Demo account works on production API (not only staging)  
- [ ] Demo has welcome coins so AI/BG-remove isn’t blocked  
- [ ] IAP products **Ready to Submit** / linked to the version  
- [ ] Screenshots show real in-app UI (not splash-only) — Guideline 2.3.3  
- [ ] Screen recording attached or linked in Notes  
- [ ] Placeholders `<<<...>>>` replaced  
- [ ] Privacy Policy URL live over HTTPS  
- [ ] TestFlight / physical device smoke: login, editor, save, restore purchases path  

### Known product gaps (fix before Apple asks again)

| Topic | Status in app today | Risk |
|-------|---------------------|------|
| Account deletion | Profile control exists; currently clears session / local data (server full wipe may still be incomplete) | Guideline 5.1.1(v) — prefer wiring API account delete before resubmit |
| UGC report + block | No dedicated in-app report/block on Online Designs yet; support email path | Guideline 1.2 — add report + block if public UGC stays |
| Demo credentials | Must be created and pasted into ASC | Guideline 2.1 access |

---

*Generated for ASC app id `6830824845` · Bundle `com.musamimuk.ios.app`*
