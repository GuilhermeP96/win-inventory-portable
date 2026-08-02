(function () {
    const meta = document.getElementById("meta");
    const machine = document.getElementById("machine");
    const firmware = document.getElementById("firmware");
    const hardware = document.getElementById("hardware");
    const encodingBadge = document.getElementById("encodingBadge");
    const dataBadge = document.getElementById("dataBadge");
    const encodingDiag = document.getElementById("encodingDiag");
    const advancedDiag = document.getElementById("advancedDiag");
    const refreshBtn = document.getElementById("refreshBtn");
    const themeBtn = document.getElementById("themeBtn");

    function kv(obj) {
        const wrap = document.createElement("div");
        wrap.className = "kv";
        Object.entries(obj).forEach(([k, v]) => {
            const key = document.createElement("strong");
            key.textContent = k;
            const val = document.createElement("span");
            val.textContent = (v === null || v === undefined || v === "") ? "n/a" : String(v);
            wrap.appendChild(key);
            wrap.appendChild(val);
        });
        return wrap;
    }

    function setBadge(el, text, kind) {
        if (!el) return;
        el.textContent = text;
        el.className = `badge ${kind || "badge-neutral"}`;
    }

    function setStatus(message, ok) {
        setBadge(dataBadge, message, ok ? "badge-ok" : "badge-warn");
    }

    function getStoredTheme() {
        try {
            return localStorage.getItem("gp96_theme") || "auto";
        } catch (err) {
            return "auto";
        }
    }

    function setStoredTheme(mode) {
        try {
            localStorage.setItem("gp96_theme", mode);
        } catch (err) {
        }
    }

    function applyTheme(mode) {
        const body = document.body;
        if (!body) return;

        if (mode === "light" || mode === "dark") {
            body.setAttribute("data-theme", mode);
        } else {
            body.removeAttribute("data-theme");
        }

        if (themeBtn) {
            const current = mode === "auto" ? "auto" : mode;
            themeBtn.textContent = `Theme: ${current}`;
        }
    }

    function nextTheme(mode) {
        if (mode === "auto") return "light";
        if (mode === "light") return "dark";
        return "auto";
    }

    function hasMojibake(text) {
        if (!text || typeof text !== "string") return false;
        const patterns = [/Ã[\x80-\xBF]/, /â[\x80-\xBF]/, /�/];
        return patterns.some((p) => p.test(text));
    }

    function detectEncodingHealth(invObj) {
        const systemInfo = invObj?.raw_refs?.systeminfo_text || "";
        const locale = invObj?.machine?.os_caption || "";
        const sourceLang = invObj?.language || "n/a";

        const suspicious = hasMojibake(systemInfo) || hasMojibake(locale);
        const browserCharset = document.characterSet || "unknown";

        return {
            browser_charset: browserCharset,
            inventory_language: sourceLang,
            mojibake_detected: suspicious,
            health: suspicious ? "warning" : "ok",
            recommendation: suspicious
                ? "Possible mojibake detected. Re-run collect/normalize with current launcher."
                : "Encoding looks healthy for loaded data."
        };
    }

    function computeCollectorScore(invObj, diag) {
        const tooling = invObj?.tooling || {};
        const cpuz = tooling.cpuz || {};
        const bginfo = tooling.bginfo || {};
        const mode = invObj?.collection_mode || "unknown";
        const nativeOk = tooling.native_source === "native" || mode === "WinPE";

        let score = 100;
        if (!nativeOk) score -= 35;
        if (!cpuz.available) score -= 10;
        if (!bginfo.available) score -= 15;
        if (bginfo.available && bginfo.exit_code === -1) score -= 5;
        if (diag.mojibake_detected) score -= 30;
        if (mode === "WinPE") score -= 8;

        if (score < 0) score = 0;
        if (score > 100) score = 100;

        return {
            score,
            mode,
            native_source: tooling.native_source || "unknown",
            cpuz_available: !!cpuz.available,
            cpuz_reason: cpuz.reason || "n/a",
            bginfo_available: !!bginfo.available,
            bginfo_exit_code: (bginfo.exit_code === undefined || bginfo.exit_code === null) ? "n/a" : String(bginfo.exit_code)
        };
    }

    function renderEncodingDiag(diag) {
        if (!encodingDiag) return;

        const grid = document.createElement("div");
        grid.className = "diag-grid";

        const items = [
            ["Browser charset", diag.browser_charset],
            ["Inventory language", diag.inventory_language],
            ["Mojibake detected", String(diag.mojibake_detected)],
            ["Recommendation", diag.recommendation]
        ];

        items.forEach(([label, value]) => {
            const box = document.createElement("div");
            box.className = "diag-item";

            const l = document.createElement("div");
            l.className = "label";
            l.textContent = label;

            const v = document.createElement("div");
            v.className = "value";
            v.textContent = value;

            box.appendChild(l);
            box.appendChild(v);
            grid.appendChild(box);
        });

        encodingDiag.innerHTML = "";
        encodingDiag.appendChild(grid);
    }

    function renderAdvancedDiag(summary) {
        if (!advancedDiag) return;

        const scoreClass = summary.score >= 85 ? "score-high" : (summary.score >= 60 ? "score-mid" : "score-low");

        const grid = document.createElement("div");
        grid.className = "diag-grid";

        const scoreBox = document.createElement("div");
        scoreBox.className = "diag-item";
        scoreBox.innerHTML = `<div class="label">Reliability Score</div><div class="value"><span class="score ${scoreClass}">${summary.score}/100</span></div>`;
        grid.appendChild(scoreBox);

        const items = [
            ["Collection mode", summary.mode],
            ["Native collector", summary.native_source],
            ["CPU-Z available", String(summary.cpuz_available)],
            ["CPU-Z reason", summary.cpuz_reason],
            ["BGInfo available", String(summary.bginfo_available)],
            ["BGInfo exit code", summary.bginfo_exit_code]
        ];

        items.forEach(([label, value]) => {
            const box = document.createElement("div");
            box.className = "diag-item";
            box.innerHTML = `<div class="label">${label}</div><div class="value">${value}</div>`;
            grid.appendChild(box);
        });

        advancedDiag.innerHTML = "";
        advancedDiag.appendChild(grid);
    }

    function clearSections() {
        machine.innerHTML = "";
        firmware.innerHTML = "";
        hardware.innerHTML = "";
        encodingDiag.innerHTML = "";
        if (advancedDiag) {
            advancedDiag.innerHTML = "";
        }
    }

    function renderInventory(inv) {
        clearSections();

        if (!inv) {
            meta.textContent = "No inventory data found. Run ..\\run.bat all first.";
            setBadge(encodingBadge, "Encoding: no data", "badge-bad");
            setBadge(dataBadge, "Data: not loaded", "badge-bad");
            return;
        }

        meta.innerHTML = `Generated: ${inv.generated_at_utc} | Mode: <span class="badge">${inv.collection_mode}</span>`;

        const diag = detectEncodingHealth(inv);
        renderEncodingDiag(diag);
        renderAdvancedDiag(computeCollectorScore(inv, diag));

        if (diag.health === "ok") {
            setBadge(encodingBadge, `Encoding: ${diag.browser_charset}`, "badge-ok");
            setBadge(dataBadge, "Data: healthy", "badge-ok");
        } else {
            setBadge(encodingBadge, `Encoding: ${diag.browser_charset}`, "badge-warn");
            setBadge(dataBadge, "Data: check text", "badge-warn");
        }

        machine.appendChild(kv(inv.machine || {}));
        firmware.appendChild(kv(inv.firmware || {}));

        const cpu = (inv.hardware && inv.hardware.cpu) ? inv.hardware.cpu[0] : null;
        const disk = (inv.hardware && inv.hardware.disks) ? inv.hardware.disks[0] : null;
        const gpu = (inv.hardware && inv.hardware.gpus) ? inv.hardware.gpus[0] : null;
        const hwData = {
            cpu: cpu ? cpu.name : "n/a",
            ram_gb: inv.machine ? inv.machine.total_ram_gb : "n/a",
            disk: disk ? `${disk.model} (${disk.size_gb} GB)` : "n/a",
            gpu: gpu ? gpu.name : "n/a",
            network_adapters: inv.hardware && inv.hardware.network_adapters ? inv.hardware.network_adapters.length : 0,
            cpuz_available: inv.tooling && inv.tooling.cpuz ? inv.tooling.cpuz.available : false,
            bginfo_available: inv.tooling && inv.tooling.bginfo ? inv.tooling.bginfo.available : false
        };
        hardware.appendChild(kv(hwData));
    }

    async function loadLatestInventory() {
        const ts = Date.now();

        try {
            if (location.protocol === "http:" || location.protocol === "https:") {
                const resp = await fetch(`../output/inventory.latest.json?ts=${ts}`, { cache: "no-store" });
                if (!resp.ok) {
                    throw new Error(`HTTP ${resp.status}`);
                }
                return await resp.json();
            }
        } catch (err) {
        }

        return new Promise((resolve, reject) => {
            window.__INVENTORY__ = undefined;
            const existing = document.getElementById("inventoryRuntimeScript");
            if (existing) {
                existing.remove();
            }

            const script = document.createElement("script");
            script.id = "inventoryRuntimeScript";
            script.src = `../output/inventory.latest.js?ts=${ts}`;
            script.onload = () => {
                if (window.__INVENTORY__) {
                    resolve(window.__INVENTORY__);
                } else {
                    reject(new Error("inventory object not loaded"));
                }
            };
            script.onerror = () => reject(new Error("script load failed"));
            document.body.appendChild(script);
        });
    }

    async function handleRefresh() {
        setStatus("Data: refreshing...", true);
        try {
            const fresh = await loadLatestInventory();
            renderInventory(fresh);
            setStatus("Data: refreshed", true);
        } catch (err) {
            setStatus("Data: refresh failed", false);
        }
    }

    if (refreshBtn) {
        refreshBtn.addEventListener("click", handleRefresh);
    }

    let themeMode = getStoredTheme();
    applyTheme(themeMode);
    if (themeBtn) {
        themeBtn.addEventListener("click", () => {
            themeMode = nextTheme(themeMode);
            setStoredTheme(themeMode);
            applyTheme(themeMode);
        });
    }

    renderInventory(window.__INVENTORY__);
})();
