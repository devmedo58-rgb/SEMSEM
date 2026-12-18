// SemsemA Chat - Private messages module
// Add before </body> in room.html:
// <script type="module" src="./messages.js"></script>
import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm";

const SUPABASE_URL = "https://phjqluxvybldyfeqekaw.supabase.co";
const SUPABASE_KEY = "sb_publishable_slWw4keLmF4A3DeoRyyZbA_FD2p0RAK";
const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);
const overlay = document.getElementById("navOverlay");
const content = document.getElementById("navContent");
const title = document.getElementById("navTitle");
const messagesButton = document.querySelector('.bottom button[data-tab="messages"]');
let activeChannel = null;
let activeFriendId = null;
let currentUserId = null;
let refreshTimer = null;

const el = (tag, cls, txt) => {
  const node = document.createElement(tag);
  if (cls) node.className = cls;
  if (txt !== undefined) node.textContent = txt;
  return node;
};
const note = (txt) => el("p", "nav-muted", txt);
const card = () => el("section", "nav-card");
const shownId = (id) => String(id || "").replace(/^DS/i, "");
const displayName = (p) => p?.display_name || ("عضو " + shownId(p?.public_id));

function stopLiveUpdates() {
  if (activeChannel) supabase.removeChannel(activeChannel);
  activeChannel = null;
  if (refreshTimer) clearInterval(refreshTimer);
  refreshTimer = null;
}
async function getUser() {
  const { data, error } = await supabase.auth.getUser();
  if (error) throw error;
  if (!data.user) throw new Error("لازم تسجل دخولك الأول من صفحة الحساب.");
  currentUserId = data.user.id;
  return data.user;
}
async function getFriends(user) {
  const { data, error } = await supabase.from("friends")
    .select("user_id,friend_id")
    .or(`user_id.eq.${user.id},friend_id.eq.${user.id}`);
  if (error) throw error;
  const ids = [...new Set((data || []).map(r => r.user_id === user.id ? r.friend_id : r.user_id))];
  if (!ids.length) return [];
  const result = await supabase.from("profiles")
    .select("id,public_id,display_name").in("id", ids);
  if (result.error) throw result.error;
  return result.data || [];
}
async function notifyMessage(messageId) {
  try {
    const { data: sessionData, error: sessionError } = await supabase.auth.getSession();
    if (sessionError) throw sessionError;
    const accessToken = sessionData.session?.access_token;
    if (!accessToken) throw new Error("جلسة تسجيل الدخول غير موجودة");

    const { data, error } = await supabase.functions.invoke("send-push", {
      body: { message_id: messageId },
      headers: { Authorization: `Bearer ${accessToken}` }
    });
    if (error) throw error;
    if (data?.error) throw new Error(data.error);
    console.log("Push notification result:", data);
  } catch (error) {
    // A push failure must never cancel or undo a successfully sent chat message.
    console.warn("Push notification could not be sent:", error);
  }
}
function styleChat() {
  if (document.getElementById("semsema-private-chat-style")) return;
  const style = document.createElement("style");
  style.id = "semsema-private-chat-style";
  style.textContent = `
    .sm-friend{display:flex;align-items:center;justify-content:space-between;gap:8px;padding:10px 2px;border-bottom:1px solid #42245c}
    .sm-friend button,.sm-send{border:0;border-radius:12px;padding:9px 13px;color:#fff;background:linear-gradient(135deg,#9222dc,#53118a)}
    .sm-chatbox{height:48vh;min-height:240px;overflow:auto;background:#0d0618;border:1px solid #61318a;border-radius:12px;padding:10px;margin:8px 0}
    .sm-msg{max-width:85%;width:max-content;padding:8px 11px;border-radius:13px;margin:7px 0;background:#29133e;overflow-wrap:anywhere}
    .sm-msg.mine{margin-right:auto;background:#552080}
    .sm-msg small{display:block;color:#d9c1ef;font-size:9px;margin-top:4px}
    .sm-compose{display:flex;gap:7px}.sm-compose input{flex:1;min-width:0;border-radius:18px;border:1px solid #74419a;background:#10071d;color:#fff;padding:11px}
  `;
  document.head.append(style);
}
async function loadMessages(friend, box) {
  const { data, error } = await supabase.from("messages")
    .select("id,sender_id,receiver_id,body,created_at")
    .or(`and(sender_id.eq.${currentUserId},receiver_id.eq.${friend.id}),and(sender_id.eq.${friend.id},receiver_id.eq.${currentUserId})`)
    .order("created_at", { ascending: true }).limit(150);
  if (error) throw error;
  box.replaceChildren();
  if (!data?.length) box.append(note("ابدأ أول رسالة بينك وبين صاحبك 💜"));
  for (const m of (data || [])) {
    const item = el("div", "sm-msg" + (m.sender_id === currentUserId ? " mine" : ""));
    item.append(document.createTextNode(m.body));
    const time = el("small", "", new Date(m.created_at).toLocaleString("ar-EG", { dateStyle: "short", timeStyle: "short" }));
    item.append(time); box.append(item);
  }
  box.scrollTop = box.scrollHeight;
}
async function openConversation(friend) {
  stopLiveUpdates();
  activeFriendId = friend.id;
  content.replaceChildren();
  const heading = el("div", "nav-row");
  heading.append(el("b", "", "💬 " + displayName(friend) + " • " + shownId(friend.public_id)));
  const back = el("button", "", "رجوع للأصدقاء");
  back.type = "button";
  back.addEventListener("click", () => renderMessages());
  heading.append(back);
  const box = el("div", "sm-chatbox");
  const compose = el("form", "sm-compose");
  const input = el("input"); input.placeholder = "اكتب رسالتك..."; input.maxLength = 2000; input.autocomplete = "off";
  const send = el("button", "sm-send", "إرسال"); send.type = "submit";
  compose.append(input, send);
  content.append(heading, box, compose);
  await loadMessages(friend, box);
  compose.addEventListener("submit", async (event) => {
    event.preventDefault();
    const body = input.value.trim();
    if (!body || send.disabled) return;
    send.disabled = true;
    try {
      const { data: insertedMessage, error } = await supabase
        .from("messages")
        .insert({ sender_id: currentUserId, receiver_id: friend.id, body })
        .select("id")
        .single();
      if (error) throw error;
      input.value = "";
      await loadMessages(friend, box);
      // Send a private push alert to the recipient. The server verifies message ownership.
      await notifyMessage(insertedMessage.id);
    } catch (e) {
      alert("تعذر إرسال الرسالة: " + (e.message || "حاول مرة تانية"));
    } finally { send.disabled = false; input.focus(); }
  });
  activeChannel = supabase.channel("private-messages-" + currentUserId + "-" + friend.id)
    .on("postgres_changes", { event: "INSERT", schema: "public", table: "messages" }, payload => {
      const m = payload.new;
      if ((m.sender_id === currentUserId && m.receiver_id === friend.id) || (m.sender_id === friend.id && m.receiver_id === currentUserId)) {
        loadMessages(friend, box).catch(err => console.warn("Message refresh failed", err));
      }
    }).subscribe();
  refreshTimer = setInterval(() => {
    if (activeFriendId === friend.id) loadMessages(friend, box).catch(() => {});
  }, 5000);
}
async function renderMessages() {
  stopLiveUpdates();
  title.textContent = "✉️ الرسائل الخاصة";
  content.replaceChildren(note("جاري تحميل أصدقائك..."));
  let user;
  try { user = await getUser(); }
  catch (e) { content.replaceChildren(el("h3", "", "🔐 تسجيل الدخول مطلوب"), note(e.message)); return; }
  try {
    const friends = await getFriends(user);
    content.replaceChildren();
    const intro = card();
    intro.append(el("h3", "", "💜 محادثاتك الخاصة"), note("اختار صديق من القائمة عشان تفتح المحادثة."));
    content.append(intro);
    if (!friends.length) { content.append(note("لسه مفيش أصدقاء عندك. أضف صديق الأول من صفحة الأعضاء.")); return; }
    for (const friend of friends) {
      const row = el("div", "sm-friend");
      row.append(el("span", "", "👤 " + displayName(friend) + " • " + shownId(friend.public_id)));
      const open = el("button", "", "فتح الشات"); open.type = "button";
      open.addEventListener("click", () => openConversation(friend).catch(e => content.append(note("تعذر فتح المحادثة: " + (e.message || "حاول تاني")))));
      row.append(open); content.append(row);
    }
  } catch (e) { content.replaceChildren(note("تعذر تحميل الأصدقاء: " + (e.message || "راجع الاتصال"))); }
}
styleChat();
if (messagesButton && overlay && content && title) {
  messagesButton.addEventListener("click", (event) => {
    event.preventDefault(); event.stopImmediatePropagation();
    document.querySelectorAll(".bottom button").forEach(b => b.classList.toggle("active", b === messagesButton));
    overlay.classList.add("show");
    renderMessages();
  }, true);
}
