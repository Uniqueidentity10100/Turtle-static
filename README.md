# Guardian Line landing page (static)

A single static page for the Guardian Line founding list. It is completely separate
from the Turtle app in this repo: no imports from `apps/` or `packages/`, not an npm
workspace, no build step. Everything lives in this `static/` folder:

| File | What it is |
| --- | --- |
| `index.html` | The whole page: inline CSS and JS, no framework. |
| `logo-reversed.svg` | Light-on-dark logo (white shield + wordmark), sized by height in the page. |
| `supabase/schema.sql` | Table, constraints and Row Level Security for the signups. |

## Open it locally

Any static file server works. From the folder that holds `index.html`:

```bash
python3 -m http.server 4321 --bind 127.0.0.1
```

Then open <http://127.0.0.1:4321/>. (Opening `index.html` straight from disk also works,
but use a server when testing Supabase.)

While the config values are still placeholders:

- Google Analytics is **not loaded** at all.
- Signups are **not saved**. On `localhost` / `127.0.0.1` the form shows the success
  panel and logs a console warning (demo mode). On any other host it shows the
  network-failure banner, so a deploy with missing keys never silently drops signups.

The "Preview states" bar under the form (Error, Sending, Network failure, Success, Reset)
only changes what is on screen. It never writes to Supabase and sends no form events to GA.
The fixed "Show grid" button overlays the 12-column grid (4 on phones) for design review.

## 1. Set up Supabase

1. Create a project at <https://supabase.com>.
2. Open **SQL Editor > New query**, paste all of `supabase/schema.sql`, and **Run**. It is safe to re-run.
   This creates `public.founding_signups` with:
   - columns `price`, `email`, `first_name`, `who`, `worry`, `created_at`, `user_agent` (no IP address);
   - check constraints on `price` (`8`, `12`, `20`, `not_sure`) and `who` (`parent`, `relative`, `caregiver`), plus length limits;
   - RLS enabled with a single **INSERT-only policy for `anon`**. There is no SELECT, UPDATE or DELETE
     for `anon`, and only the form's columns are insertable.
3. Go to **Project Settings > API** and copy the **Project URL** and the **anon / publishable** key.
4. In `index.html`, find the `CONFIG` block at the top of the script and replace the placeholders:

   ```js
   var CONFIG = {
     SUPABASE_URL: 'https://YOUR-PROJECT-REF.supabase.co',
     SUPABASE_ANON_KEY: 'YOUR-SUPABASE-ANON-KEY',
     GA_MEASUREMENT_ID: 'G-XXXXXXXXXX'
   };
   ```

   > **Never** use the `service_role` / secret key here. This file is public. The page
   > refuses to create a client if the key looks like a service_role or `sb_secret_` key.

Read signups in the dashboard (**Table Editor > founding_signups**) or from a trusted
server with the service_role key. The browser can't read them back, by design.
Duplicate emails are allowed (a re-submit shouldn't show an error), so dedupe on
`lower(email)` when you export.

supabase-js is loaded from jsDelivr, pinned to `@supabase/supabase-js@2.49.4` with a
Subresource Integrity hash. To upgrade, change the version and regenerate the hash:

```bash
curl -s https://cdn.jsdelivr.net/npm/@supabase/supabase-js@VERSION/dist/umd/supabase.js | openssl dgst -sha384 -binary | openssl base64 -A
```

## 2. Set up Google Analytics 4

1. In GA4, create a property and a **Web** data stream for your domain.
2. Copy the **Measurement ID** (`G-…`) into `GA_MEASUREMENT_ID` in the `CONFIG` block.
3. Optional: in the data stream's **Enhanced measurement** settings, turn off
   "Form interactions" to avoid duplicates of the form events below.

What is sent (labels are the page's own fixed copy, never anything a visitor typed):

| Event | Params |
| --- | --- |
| `page_view` | sent by `gtag config`; `page_location` has the query string and hash stripped |
| `section_view` | `section_id` (hero, how, trust, join, faq, footer), once per section |
| `link_click` | `label`, `link_target` (`#anchor`, hostname, or `mailto`) |
| `button_click` | `label` |
| `chip_click` | `label` (the example chips in the hero card) |
| `faq_toggle` | `label` (the question), `state` (`open` / `close`) |
| `option_select` | `group` (`price` / `who`), `value` |
| `form_start` | `form_id` |
| `form_validation_error` | `form_id`, `fields` (field **names** only, e.g. `price,email`), `error_count` |
| `form_submit_success` | `form_id`, `price`, `who` |
| `form_submit_failure` | `form_id`, `reason` |

Email, first name and the free-text answer are never sent to GA. Google signals and ad
personalisation are turned off. If you will have visitors in the EU/UK, add a consent
banner (or Consent Mode) before turning GA on.

## 3. Deploy

There is nothing to build. Upload the contents of `static/` (keep `logo-reversed.svg`
next to `index.html`) to any static host:

- **Netlify / Cloudflare Pages / Vercel:** create a site with the publish directory set to
  the folder that holds `index.html` (the repo root in Turtle-static, `static` inside Turtle) and no build command, or drag the folder into Netlify Drop.
- **GitHub Pages / S3 / any web server:** serve the folder as-is.

After deploying, submit the form once and check the row appears in Supabase, and check
GA4 **Realtime** for the events.
