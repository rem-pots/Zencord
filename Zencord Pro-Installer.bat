@echo off
title Zencord Installer
cd /d "%~dp0"
set "PATH=%PATH%;%ProgramFiles%\nodejs;%ProgramFiles%\Git\cmd;%APPDATA%\npm"

where git >nul 2>nul || winget install -e --id Git.Git || goto :fail
where node >nul 2>nul || winget install -e --id OpenJS.NodeJS.LTS || goto :fail
where pnpm >nul 2>nul || call npm install -g pnpm || goto :fail

node -e "const fs=require('fs');fs.writeFileSync('zencord.js',fs.readFileSync(process.argv[1],'utf8').split(/^:JS\r?$/m)[1])" "%~f0" || goto :fail
node zencord.js || goto :fail

echo.
echo Done. Fully quit Discord from the tray, then open it again.
pause
exit /b 0

:fail
echo.
echo Something failed. Copy the error above. If a tool was just installed, run this file again.
pause
exit /b 1
:JS
// Zencord: rebrands a fresh Vencord checkout, builds it and injects it into Discord.
// Vencord is (c) Vendicated and contributors, GPL-3.0-or-later.
// Usage: node zencord.js
const { execSync } = require("child_process");
const fs = require("fs");
const path = require("path");

const DIR = path.resolve("Zencord");
const run = (cmd, cwd = DIR) => execSync(cmd, { cwd, stdio: "inherit" });

if (!fs.existsSync(DIR))
    run("git clone https://github.com/Vendicated/Vencord.git Zencord", process.cwd());

run("git checkout -- src");
run("pnpm install --frozen-lockfile");

const ts = require(require.resolve("typescript", { paths: [DIR] }));
// Only the standalone word: leaves window.Vencord, Vencord.Plugins, URLs and paths alone.
const WORD = /(?<![.\w/\\@$-])Vencord(?![\w/\\[-]|\.\w)/g;

function rebrand(file) {
    const text = fs.readFileSync(file, "utf8");
    const source = ts.createSourceFile(file, text, ts.ScriptTarget.Latest, true);
    const edits = [];

    (function visit(node) {
        // drop the View Source Code quick action
        const el = ts.isJsxElement(node) ? node.openingElement : ts.isJsxSelfClosingElement(node) ? node : null;
        if (el && el.attributes.properties.some(a => /source code/i.test(a.getText()))) {
            const inJsx = ts.isJsxElement(node.parent) || ts.isJsxFragment(node.parent);
            edits.push([node.getStart(), node.end, inJsx ? "{null}" : "null"]);
            console.log("Removed View Source Code");
            return;
        }
        // drop Vencord's donate and supporter cards from the UI
        const tag = ts.isJsxElement(node) ? node.openingElement.tagName
            : ts.isJsxSelfClosingElement(node) ? node.tagName : null;
        if (tag && /^(Donate\w*|\w*Donor\w*|SpecialCard|Contributor\w*Card)$/.test(tag.getText())) {
            const inJsx = ts.isJsxElement(node.parent) || ts.isJsxFragment(node.parent);
            edits.push([node.getStart(), node.end, inJsx ? "{null}" : "null"]);
            return;
        }

        const visible =
            ts.isStringLiteral(node) || ts.isJsxText(node) ||
            ts.isNoSubstitutionTemplateLiteral(node) || ts.isTemplateHead(node) ||
            ts.isTemplateMiddle(node) || ts.isTemplateTail(node);
        const isModulePath = node.parent &&
            (ts.isImportDeclaration(node.parent) || ts.isExportDeclaration(node.parent));

        if (visible && !isModulePath) {
            const start = node.pos + (ts.isJsxText(node) ? 0 : node.getStart() - node.pos);
            const old = text.slice(start, node.end);
            const next = old.replace(WORD, "Zencord");
            if (next !== old) edits.push([start, node.end, next]);
        }
        ts.forEachChild(node, visit);
    })(source);

    if (!edits.length) return 0;
    let out = text;
    for (const [start, end, next] of edits.reverse())
        out = out.slice(0, start) + next + out.slice(end);
    fs.writeFileSync(file, out);
    return 1;
}

function walk(dir) {
    return fs.readdirSync(dir, { withFileTypes: true }).reduce((count, entry) => {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) return count + walk(full);
        return count + (/\.tsx?$/.test(entry.name) ? rebrand(full) : 0);
    }, 0);
}

console.log(`Rebranded ${walk(path.join(DIR, "src"))} files to Zencord`);

const pluginDir = path.join(DIR, "src", "userplugins", "zencord");
fs.mkdirSync(pluginDir, { recursive: true });
fs.writeFileSync(path.join(pluginDir, "index.ts"), "/* Zencord extras. SPDX-License-Identifier: GPL-3.0-or-later */\nimport { definePluginSettings } from \"@api/Settings\";\nimport definePlugin, { OptionType } from \"@utils/types\";\n\nconst WIZARD = \"/**\\n* @name WizardUI\\n* @author NEBULYS\\n* @authorLink https://github.com/GoldenLys\\n* @version 1.91\\n* @invite SBuYeHh\\n* @description An amazing modular and fully customizable theme, made with 💖 by NEBULYS.\\n* @website https://nebulys.eu/themegen\\n*/\\n\\n@import url(\\\"https://fonts.googleapis.com/css?family=Quicksand&amp;display=swap\\\");\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/base.css\\\");\\n\\n/* \\n    PurpleServerList.css\\n\\n  This is an addon that moves the servers to the top with an horizontal width.\\n*/\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/PurpleServerList.css\\\");\\n\\n/* \\n    LettersInPSL.css\\n    -  requires: PurpleServerList\\n\\n  This is a modification for PurpleServerList which replaces the folders icons with letters.\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/LettersInPSL.css\\\"); \\n*/\\n\\n/* \\n    AlternateFoldersInPSL.css \\n    - requires: PurpleServerList, LettersInPSL (optionnal)\\n\\n  This addon modifies the view of closed folders in PurpleServerList, to make it show the 4 servers inside a folder in a 2x2 grid.\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/AlternateFoldersInPSL.css\\\");\\n*/\\n\\n/* \\n    HoverMembers.css\\n\\n  This is an addon that makes the members list hidden until you hover it.\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/HoverMembers.css\\\"); \\n*/\\n\\n/* \\n    UserIsTyping.css\\n\\n  This is an addon that moves the \\\"user is typing\\\" text to the bottom of the app, like the default discord.\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/UserIsTyping.css\\\"); \\n*/\\n\\n/* \\n    EvenMoreColors/[number from 1 to 10].css\\n\\n  This is an addon that recolors alot of elements in the app with the main theme color but you can even add an RGB animated effect if you change the number before the \\\".css\\\" (with a maximum of 10 colors).\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/EvenMoreColors/1.css\\\"); \\n*/\\n\\n/* \\n    EvenMoreBackgrounds/[number from 1 to 10].css\\n\\n  This is an addon that add support for animated backgrounds / changing backgrounds every x seconds; if you change the number before the \\\".css\\\" (with a maximum of 10 images).\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/EvenMoreBackgrounds/1.css\\\"); \\n*/\\n\\n/* \\n    UniqueGroupsIcons.css\\n\\n  This is an addon that adds unique emojis/icons for the server groups, full list of icons is available on the discord server.\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/UniqueGroupsIcons.css\\\"); \\n*/\\n\\n/* \\n    NoRoleGradient.css\\n\\n  This is an addon that removes the gradients from the role colors. \\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/NoRoleGradient.css\\\"); \\n*/\\n\\n/* \\n    NoRoleFont.css\\n\\n  This is an addon that removes the custom font from usernames.\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/NoRoleFont.css\\\"); \\n*/\\n\\n/* \\n    NoNameplates.css\\n  \\nThis is an addon that removes the custom nameplates in the members list.\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/NoNameplates.css\\\"); \\n*/\\n\\n/* \\n    Vitrum.css\\n  \\nThis is an addon that add a blur/glassy effect to the app.\\n\\n@import url(\\\"https://goldenlys.github.io/WizardUI/addons/Vitrum.css\\\"); \\n*/\\n\\n\\n:root {\\n    /* GENERAL */\\n    --Watermark: \\\"- WizardUI v\\\" var(--version);\\n    --font: 'Quicksand', 'emoji', sans-serif;\\n    --logo: url(\\\"https://goldenlys.github.io/WizardUI/images/home.png\\\");\\n    --sendmessage-text-lines: 8;\\n\\n    /* COLORS */\\n    --Primary: rgb(117 76 205);\\n    --Text: rgb(255, 255, 255);\\n    --text-link: var(--Primary);\\n    --text-shadow: rgb(0 0 0);\\n    --Highlighted: rgba(117 76 205 / 50%);\\n    --MessageHover: transparent;\\n    --Unread: rgb(173, 16, 16);\\n\\n    /* STATUS */\\n    --Online: rgb(0, 255, 6);\\n    --Idle: rgb(18, 100, 239);\\n    --Unavailable: rgb(228, 15, 0);\\n    --Offline: rgb(90, 95, 100);\\n    --Streaming: rgb(110, 0, 196);\\n\\n    /* UI */\\n    --grey: rgb(18, 19, 31);\\n    --grey5: rgba(18, 19, 31, .75);\\n    --darkgrey: rgb(10, 10, 20);\\n    --darkgrey5: rgba(10, 10, 20, .75);\\n    --ui-success: rgb(69, 208, 34);\\n    --ui-warning: rgb(238, 165, 30);\\n    --ui-error: rgb(208, 34, 34);\\n    --Hover: rgb(18 19 31 / 50%);\\n\\n    /* BACKGROUNDS */\\n    --background: url(\\\"https://goldenlys.github.io/WizardUI/images/backgrounds/nebula.jpg\\\");\\n    --bg-titlebar: rgba(0, 0, 0, 0.65);\\n    --bg-servers: rgba(0, 0, 0, 0.65);\\n    --bg-ui: rgba(0, 0, 0, 0.65);\\n    --bg-ui-elements: rgba(0, 0, 0, 0.65);\\n    --bg-chatbox: rgba(0, 0, 0, 0.5);\\n    --bg-sendmessage: rgba(0, 0, 0, 0.65);\\n    --bg-members: rgba(0, 0, 0, 0.65);\\n    --bg-chat-elements: rgba(0, 0, 0, 0.5);\\n    --bg-settings: var(--darkgrey);\\n    --bg-colorprofile: rgba(0, 0, 0, 0.5);\\n    --bg-alt-message: transparent;\\n\\n    /* RGB (disabled by default) */\\n    --ColorTime: 2s;\\n    --Color2: rgb(0, 225, 255);\\n    --Color3: rgb(0 0 0);\\n    --Color4: rgb(0 0 0);\\n    --Color5: rgb(0 0 0);\\n    --Color6: rgb(0 0 0);\\n    --Color7: rgb(0 0 0);\\n    --Color8: rgb(0 0 0);\\n    --Color9: rgb(0 0 0);\\n    --Color10: rgb(0 0 0);\\n\\n    /* EMB (disabled by default) */\\n    --BackgroundTime: 60s;\\n    --EMB_1: url(\\\"none\\\");\\n    --EMB_2: url(\\\"none\\\");\\n    --EMB_3: url(\\\"none\\\");\\n    --EMB_4: url(\\\"none\\\");\\n    --EMB_5: url(\\\"none\\\");\\n    --EMB_6: url(\\\"none\\\");\\n    --EMB_7: url(\\\"none\\\");\\n    --EMB_8: url(\\\"none\\\");\\n    --EMB_9: url(\\\"none\\\");\\n\\n    /* MISCS */\\n    --ServerSize: 45px;\\n    --ServerPills: var(--Primary);\\n    --ServerFoldersColor: var(--Primary);\\n    --Rounding: 5px;\\n    --AvatarRounding: var(--Rounding);\\n\\n    /* \\n        SHOWN BUTTONS IN THE MESSSAGE BOX\\n\\n      Choose between 'none' or 'flex'\\n      none will disable / hide the button and flex will make it appear again\\n    \\n    */\\n    --Show_Gift_Button: none;\\n    --Show_GIF_Button: none;\\n    --Show_Sticker_Button: none;\\n    --Show_Apps_Button: flex;\\n    --Show_Now_Playing_Tab: flex;\\n    --Show_Category_Visibility_Icon: flex;\\n\\n    /* VITRUM ADDON EFFECT */\\n    --VitrumBlur: 8px;\\n}\";\n\nconst THEMES: Record<string, string[]> = {\n    // background, sidebar, surface, accent\n    Sakura: [\"#1f1419\", \"#2a1a22\", \"#3a2430\", \"#ff7eb6\"],\n    Matcha: [\"#121a14\", \"#18231b\", \"#233228\", \"#8fd694\"],\n    Ocean: [\"#0b1620\", \"#102030\", \"#193044\", \"#38bdf8\"]\n};\n\nlet style: HTMLStyleElement | null = null;\n\nfunction themeCss(name: string) {\n    if (name === \"WizardUI\") return WIZARD;\n    const t = THEMES[name];\n    if (!t) return \"\";\n    const [bg, side, surface, accent] = t;\n    return `.theme-dark, .visual-refresh.theme-dark {\n        --background-primary: ${bg} !important;\n        --background-secondary: ${side} !important;\n        --background-tertiary: ${bg} !important;\n        --background-base-low: ${side} !important;\n        --background-base-lower: ${bg} !important;\n        --background-base-lowest: ${bg} !important;\n        --chat-background-default: ${surface} !important;\n        --background-surface-high: ${surface} !important;\n        --brand-500: ${accent} !important;\n        --text-link: ${accent} !important;\n    }\n    ::-webkit-scrollbar-thumb { background: ${accent} !important; border-radius: 8px; }`;\n}\n\nfunction apply() {\n    if (!style) return;\n    const s = settings.store;\n    let css = themeCss(s.ui);\n    if (s.zenMode) css += `[class*=\"guilds_\"], [class*=\"sidebarList_\"], [class*=\"membersWrap_\"] { display: none !important; }`;\n    if (s.privacyBlur) css += `[id^=\"message-content-\"], [id^=\"message-accessories-\"], [class*=\"username_\"] { filter: blur(6px); }\n        [class*=\"messageListItem_\"]:hover * { filter: none !important; }`;\n    if (s.roundAvatars === false) css += `[class*=\"avatar_\"] { border-radius: 8px !important; }`;\n    style.textContent = css;\n}\n\nconst later = () => setTimeout(apply, 0);\n\nconst settings = definePluginSettings({\n    ui: {\n        type: OptionType.SELECT,\n        description: \"Zencord theme (needs Discord in dark mode)\",\n        options: [\"WizardUI\", \"Sakura\", \"Matcha\", \"Ocean\", \"Off\"].map((v, i) => ({ label: v, value: v, default: i === 0 })),\n        onChange: later\n    },\n    zenMode: { type: OptionType.BOOLEAN, description: \"Zen mode: hide side panels (Alt+Z)\", default: false, onChange: later },\n    privacyBlur: { type: OptionType.BOOLEAN, description: \"Blur messages until hovered (Alt+B)\", default: false, onChange: later },\n    roundAvatars: { type: OptionType.BOOLEAN, description: \"Round avatars\", default: true, onChange: later }\n});\n\nfunction onKey(e: KeyboardEvent) {\n    if (!e.altKey || e.ctrlKey || e.metaKey) return;\n    const s = settings.store;\n    if (e.code === \"KeyZ\") s.zenMode = !s.zenMode;\n    else if (e.code === \"KeyB\") s.privacyBlur = !s.privacyBlur;\n    else if (e.code === \"KeyT\") {\n        const names = [\"WizardUI\", ...Object.keys(THEMES), \"Off\"];\n        s.ui = names[(names.indexOf(s.ui) + 1) % names.length];\n    } else return;\n    e.preventDefault();\n    apply();\n}\n\nexport default definePlugin({\n    name: \"Zencord\",\n    description: \"Themes (Alt+T), Zen mode (Alt+Z) and privacy blur (Alt+B)\",\n    authors: [{ name: \"Zencord\", id: 0n }],\n    enabledByDefault: true,\n    settings,\n    start() {\n        style = document.head.appendChild(document.createElement(\"style\"));\n        apply();\n        document.addEventListener(\"keydown\", onKey);\n    },\n    stop() {\n        document.removeEventListener(\"keydown\", onKey);\n        style?.remove();\n        style = null;\n    }\n});\n");


// remove the Cloud settings section
function removeCloud() {
    const file = path.join(DIR, "src", "plugins", "_core", "settings.tsx");
    const text = fs.readFileSync(file, "utf8");
    const source = ts.createSourceFile(file, text, ts.ScriptTarget.Latest, true);
    const cuts = [];
    (function visit(node) {
        if (ts.isArrayLiteralExpression(node.parent || source)) {
            const code = node.getText();
            if (/CloudTab|cloud_panel|_cloud\b|VencordCloud|ZencordCloud/.test(code) &&
                !/PluginsTab|ThemesTab|BackupAndRestore|UpdaterTab/.test(code)) {
                const comma = /^\s*,/.exec(text.slice(node.end));
                cuts.push([node.getStart(), node.end + (comma ? comma[0].length : 0)]);
                return;
            }
        }
        ts.forEachChild(node, visit);
    })(source);
    let out = text;
    for (const [start, end] of cuts.reverse()) out = out.slice(0, start) + out.slice(end);
    fs.writeFileSync(file, out);
    console.log(cuts.length ? "Removed the Cloud section" : "Cloud section already removed or not found");
}
removeCloud();




run("pnpm build --disable-updater");
run("pnpm inject"); // opens the installer: pick your Discord install
