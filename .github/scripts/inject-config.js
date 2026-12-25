const fs = require("fs");
const path = require("path");

const targetPath = path.join(process.cwd(), "www", "index.html");
let content = fs.readFileSync(targetPath, "utf8");

function replaceConst(src, name, envVal, label) {
  const val = (envVal || "").trim();
  if (!val) {
    console.log(`No ${label} secret set; keeping empty default.`);
    return src;
  }
  const re = new RegExp(`const ${name} = "[^"]*";`);
  if (!re.test(src)) {
    throw new Error(`Could not locate constant ${name} in www/index.html`);
  }
  console.log(`Injected ${label} from GitHub Secret.`);
  return src.replace(re, `const ${name} = ${JSON.stringify(val)};`);
}

content = replaceConst(content, "DEFAULT_CLERK_PUBLISHABLE_KEY", process.env.CLERK_PK, "CLERK_PUBLISHABLE_KEY");
content = replaceConst(content, "DEFAULT_SUPABASE_URL", process.env.SB_URL, "SUPABASE_URL");
content = replaceConst(content, "DEFAULT_SUPABASE_ANON_KEY", process.env.SB_ANON, "SUPABASE_ANON_KEY");

fs.writeFileSync(targetPath, content, "utf8");
