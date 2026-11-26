// Anchor WBM Docs — 公共交互
(function () {
  // ---- 主题:默认浅色(黑 logo),可切暗色(白 logo),记住选择 ----
  const root = document.documentElement;
  const saved = localStorage.getItem("awbm-theme");
  if (saved) root.setAttribute("data-theme", saved);

  function bindTheme() {
    const btn = document.getElementById("theme-toggle");
    if (!btn) return;
    const sync = () => {
      btn.textContent = root.getAttribute("data-theme") === "dark" ? "☀️" : "🌙";
      btn.title = "切换深色 / 浅色";
    };
    btn.addEventListener("click", () => {
      const next = root.getAttribute("data-theme") === "dark" ? "light" : "dark";
      root.setAttribute("data-theme", next);
      localStorage.setItem("awbm-theme", next);
      sync();
    });
    sync();
  }

  // ---- 移动端侧边栏 ----
  function bindMenu() {
    const btn = document.getElementById("menu-toggle");
    const sb = document.querySelector(".sidebar");
    if (!btn || !sb) return;
    btn.addEventListener("click", () => sb.classList.toggle("open"));
    document.addEventListener("click", (e) => {
      if (sb.classList.contains("open") && !sb.contains(e.target) && e.target !== btn) {
        sb.classList.remove("open");
      }
    });
  }

  // ---- 代码块复制按钮 ----
  function addCopyButtons() {
    document.querySelectorAll("pre").forEach((pre) => {
      const btn = document.createElement("button");
      btn.className = "copy-btn";
      btn.textContent = "Copy";
      btn.addEventListener("click", async () => {
        const code = pre.querySelector("code");
        const text = (code ? code.innerText : pre.innerText).replace(/^Copy\n/, "");
        try {
          await navigator.clipboard.writeText(text);
          btn.textContent = "Copied ✓";
        } catch (e) {
          btn.textContent = "Failed";
        }
        setTimeout(() => (btn.textContent = "Copy"), 1600);
      });
      pre.appendChild(btn);
    });
  }

  // ---- Tabs ----
  function bindTabs() {
    document.querySelectorAll(".tabs").forEach((tabs) => {
      const btns = tabs.querySelectorAll(".tab-btn");
      btns.forEach((btn) => {
        btn.addEventListener("click", () => {
          btns.forEach((b) => b.classList.remove("active"));
          tabs.querySelectorAll(".tab-pane").forEach((p) => p.classList.remove("active"));
          btn.classList.add("active");
          const pane = tabs.querySelector(btn.dataset.target);
          if (pane) pane.classList.add("active");
        });
      });
    });
  }

  document.addEventListener("DOMContentLoaded", () => {
    bindTheme();
    bindMenu();
    addCopyButtons();
    bindTabs();
  });
})();
