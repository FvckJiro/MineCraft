1. Put this folder in a new GitHub repo and import it in Vercel (preset: Other).
2. Vercel > Storage: add Upstash Redis and connect it to the project.
3. Vercel > Settings > Environment Variables: ADMIN_PASSWORD (16+ characters). Redeploy.
4. Set loaderUrl in config.js.
5. In xQi-Loader.lua set Config.Website to the new site URL and Config.GetKeyURL to <site>/getkey.
Admin page: <site>/admin
