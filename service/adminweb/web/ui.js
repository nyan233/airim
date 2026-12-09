export function el(tag, attrs = {}, ...children) {
  const node = document.createElement(tag);
  for (const [key, value] of Object.entries(attrs)) {
    if (value == null || value === false) continue;
    if (key.startsWith("on")) node.addEventListener(key.slice(2), value);
    else node.setAttribute(key, value === true ? "" : value);
  }
  for (const child of children.flat(Infinity)) {
    if (child != null && child !== false) node.append(child instanceof Node ? child : document.createTextNode(String(child)));
  }
  return node;
}

export function button(label, click, extra = "") {
  return el("button", {type: "button", class: `button ${extra}`, onclick: click}, label);
}

export function heading(title, description, actions) {
  return el("div", {class: "page-head"},
    el("div", {}, el("h1", {}, title), description && el("p", {}, description)), actions);
}

export function panel(title, content, actions) {
  return el("section", {class: "panel"},
    el("div", {class: "panel-head"}, el("h2", {}, title), actions),
    el("div", {class: "panel-body"}, content));
}

export function badge(text, kind = "") {
  return el("span", {class: `tag ${kind}`}, text);
}

export function code(value) {
  return el("code", {}, value);
}

export function pre(value) {
  return el("pre", {}, typeof value === "string" ? value : JSON.stringify(value, null, 2));
}

export function notice() {
  return el("div", {class: "notice", role: "status", "aria-live": "polite", hidden: true});
}

export function showNotice(node, message, error = false) {
  node.hidden = !message;
  node.classList.toggle("error", error);
  node.textContent = message || "";
}

export function field(label, name, opts = {}) {
  const {value, type = "text", options, ...attrs} = opts;
  let input;
  if (options) {
    input = el("select", {name, ...attrs}, options.map(x => el("option", {value: x.value}, x.label)));
  } else if (type === "textarea") {
    input = el("textarea", {name, ...attrs});
  } else {
    input = el("input", {name, type, ...attrs});
  }
  if (type === "checkbox") {
    input.checked = !!value;
    return el("label", {class: "field-check"}, input, label);
  }
  if (value != null) input.value = value;
  return el("label", {class: "field"}, el("span", {}, label), input);
}

export function createForm(fields, submit, run, options = {}) {
  let busy = false;
  const status = notice();
  const submitButton = el("button", {type: "submit", class: "button primary"}, submit);
  const actions = options.cancel ? el("div", {class: "dialog-actions"}, options.cancel, submitButton) : submitButton;
  const node = el("form", {class: options.inline ? "form-inline" : "form", onsubmit: async event => {
    event.preventDefault();
    if (busy) return;
    busy = true;
    submitButton.disabled = true;
    showNotice(status, "");
    try {
      const result = await run(new FormData(node), node);
      showNotice(status, result);
    } catch (error) {
      showNotice(status, error.message, true);
    } finally {
      busy = false;
      submitButton.disabled = false;
    }
  }}, fields, actions, status);
  return node;
}

export function openDialog(title, fields, submit, run) {
  const dialog = el("dialog", {"aria-label": title});
  const close = button("取消", () => dialog.close());
  dialog.append(el("div", {class: "dialog-head"}, el("h2", {}, title)),
    createForm(fields, submit, async (data, form) => {
      await run(data, form);
      dialog.close();
    }, {cancel: close}));
  dialog.addEventListener("close", () => dialog.remove(), {once: true});
  document.body.append(dialog);
  dialog.showModal();
}

export function table(columns, rows, empty = "没有记录") {
  return el("div", {class: "table-scroll"},
    el("table", {},
      el("thead", {}, el("tr", {}, columns.map(label => el("th", {scope: "col"}, label)))),
      el("tbody", {}, rows.length ? rows.map(row => el("tr", {}, row.map(value => el("td", {}, value ?? "—"))))
        : el("tr", {}, el("td", {colspan: columns.length, class: "empty"}, empty)))));
}

export function pager({title, actions, columns, load, first = 0, paginated = true}) {
  const output = el("div", {"aria-live": "polite"});
  let cursor = first;
  let trail = [];
  let serial = 0;
  function navigation(next, busy) {
    if (!paginated) return el("span", {hidden: true});
    const back = button("上一页", () => {
      cursor = trail.pop();
      refresh();
    });
    const forward = button("下一页", () => {
      trail.push(cursor);
      cursor = next;
      refresh();
    });
    back.disabled = busy || !trail.length;
    forward.disabled = busy || !next;
    return el("div", {class: "pager"}, back, forward);
  }
  async function refresh(reset = false) {
    if (reset) {
      cursor = first;
      trail = [];
    }
    const active = ++serial;
    output.replaceChildren(el("p", {class: "empty"}, "正在加载…"), navigation(null, true));
    try {
      const {rows, next} = await load(cursor);
      if (serial === active) output.replaceChildren(table(columns, rows), navigation(next, false));
    } catch (error) {
      if (serial === active) output.replaceChildren(el("div", {class: "panel-body"},
        el("p", {class: "notice error", role: "alert"}, error.message)),
      navigation(null, false));
    }
  }
  const node = el("section", {class: "panel"},
    el("div", {class: "panel-head"}, el("h2", {}, title), actions), output);
  refresh();
  return {node, refresh};
}

export function reasonField() {
  return field("操作原因", "reason", {required: true, maxlength: 512});
}

export function asID(data, name) {
  const value = Number(data.get(name));
  if (!Number.isSafeInteger(value) || value <= 0) throw new Error("请输入有效的数字 ID。");
  return value;
}
