(function () {
  "use strict";

  const status = document.getElementById("copy-status");
  let toastTimer;

  function toast(message) {
    if (!status) return;
    status.textContent = message;
    status.classList.add("is-visible");
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(function () {
      status.classList.remove("is-visible");
    }, 1800);
  }

  function legacyCopy(text) {
    const area = document.createElement("textarea");
    area.value = text;
    area.setAttribute("readonly", "");
    area.style.cssText =
      "position:fixed;top:0;left:0;width:2px;height:2px;opacity:0;";
    document.body.appendChild(area);
    area.focus();
    area.select();
    area.setSelectionRange(0, text.length);

    let ok = false;
    try {
      ok = document.execCommand("copy");
    } catch (error) {
      ok = false;
    }

    area.remove();
    return ok;
  }

  async function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) {
      let write;

      try {
        write = navigator.clipboard.writeText(text);
      } catch (error) {
        write = Promise.reject(error);
      }

      const ok = await Promise.race([
        Promise.resolve(write).then(
          function () {
            return true;
          },
          function () {
            return false;
          }
        ),
        new Promise(function (resolve) {
          window.setTimeout(resolve, 600, false);
        }),
      ]);

      if (ok) return true;
    }

    return legacyCopy(text);
  }

  function selectCommand(button) {
    const row = button.closest(".row");
    const cmd = row && row.querySelector(".cmd");
    const selection = window.getSelection();

    if (!cmd || !selection) return false;

    const range = document.createRange();
    range.selectNodeContents(cmd);
    selection.removeAllRanges();
    selection.addRange(range);
    return true;
  }

  async function handleCopy(button, text) {
    const label = button.dataset.label || button.textContent.trim();
    button.dataset.label = label;

    const ok = await copyText(text);

    button.textContent = ok ? "已复制" : "复制失败";
    button.classList.toggle("is-done", ok);

    if (ok) {
      toast("已复制到剪贴板");
    } else if (button.hasAttribute("data-copy")) {
      selectCommand(button);
      toast("复制失败，已选中命令，请按 Ctrl+C");
    } else {
      toast("复制失败，请手动选择命令");
    }

    window.clearTimeout(button.timer);
    button.timer = window.setTimeout(function () {
      button.textContent = label;
      button.classList.remove("is-done");
    }, 1600);
  }

  document.addEventListener("click", function (event) {
    const target = event.target instanceof Element ? event.target : null;
    if (!target) return;

    const copyButton = target.closest("[data-copy]");
    if (copyButton) {
      handleCopy(copyButton, copyButton.dataset.copy);
      return;
    }

    const allButton = target.closest("[data-copy-all]");
    if (!allButton) return;

    const container = document.querySelector(allButton.dataset.copyAll);
    if (!container) return;

    const commands = Array.prototype.map.call(
      container.querySelectorAll(".cmd"),
      function (node) {
        return node.textContent.trim();
      }
    );

    handleCopy(allButton, commands.join("\r\n"));
  });
})();
