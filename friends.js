// SemsemA Chat - Friends module
// Add this script before </body> in room.html:
// <script type="module" src="./friends.js"></script>

import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm";

const SUPABASE_URL = "https://phjqluxvybldyfeqekaw.supabase.co";
const SUPABASE_KEY = "sb_publishable_slWw4keLmF4A3DeoRyyZbA_FD2p0RAK";
const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);

const overlay = document.getElementById("navOverlay");
const content = document.getElementById("navContent");
const title = document.getElementById("navTitle");
const membersButton = document.querySelector('.bottom button[data-tab="members"]');

const el = (tag, cls, txt) => {
  const node = document.createElement(tag);
  if (cls) node.className = cls;
  if (txt !== undefined) node.textContent = txt;
  return node;
};
const card = () => el("section", "nav-card");
const note = (txt) => el("p", "nav-muted", txt);
const action = (txt, fn) => {
  const b = el("button", "", txt);
  b.type = "button";
  b.addEventListener("click", fn);
  return b;
};
const shownId = (id) => String(id || "").replace(/^DS/i, "");
const cleanId = (id) => String(id || "").trim().replace(/^DS/i, "").replace(/\s+/g, "").toUpperCase();
const displayName = (p) => p?.display_name || ("عضو " + shownId(p?.public_id));

async function currentUser() {
  const { data, error } = await supabase.auth.getUser();
  if (error) throw error;
  if (!data.user) throw new Error("لازم تسجل دخولك الأول من صفحة الحساب.");
  return data.user;
}

// Send a push notification after the friend request is safely saved.
async function notifyFriendRequest(requestId) {
  try {
    const { data: sessionData, error: sessionError } = await supabase.auth.getSession();
    if (sessionError) throw sessionError;
    const accessToken = sessionData.session?.access_token;
    if (!accessToken) throw new Error("جلسة تسجيل الدخول غير موجودة");

    const { data, error } = await supabase.functions.invoke("send-push", {
      // The Edge Function expects the request ID as a string.
      body: { friend_request_id: String(requestId) },
      headers: { Authorization: `Bearer ${accessToken}` }
    });
    if (error) throw error;
    if (data?.error) throw new Error(data.error);
    console.log("Friend request push result:", data);
  } catch (error) {
    console.warn("Friend request notification could not be sent:", error);
  }
}

function sectionHeading(txt) {
  return el("h3", "", txt);
}
function setBusy(button, busy, label) {
  button.disabled = busy;
  if (busy) button.textContent = "جاري التنفيذ...";
  else if (label) button.textContent = label;
}

async function loadFriends(user) {
  const { data, error } = await supabase
    .from("friends")
    .select("user_id,friend_id")
    .or(`user_id.eq.${user.id},friend_id.eq.${user.id}`);
  if (error) throw error;
  const ids = [...new Set((data || []).map(r => r.user_id === user.id ? r.friend_id : r.user_id))];
  if (!ids.length) return [];
  const result = await supabase.from("profiles").select("id,public_id,display_name").in("id", ids);
  if (result.error) throw result.error;
  return result.data || [];
}

async function loadRequests(user, direction) {
  const field = direction === "in" ? "receiver_id" : "sender_id";
  const { data, error } = await supabase.from("friend_requests")
    .select("id,sender_id,receiver_id,status,created_at")
    .eq(field, user.id).eq("status", "pending")
    .order("created_at", { ascending: false });
  if (error) throw error;
  const ids = [...new Set((data || []).map(r => direction === "in" ? r.sender_id : r.receiver_id))];
  let profiles = [];
  if (ids.length) {
    const result = await supabase.from("profiles").select("id,public_id,display_name").in("id", ids);
    if (result.error) throw result.error;
    profiles = result.data || [];
  }
  const byId = new Map(profiles.map(p => [p.id, p]));
  return (data || []).map(r => ({ ...r, person: byId.get(direction === "in" ? r.sender_id : r.receiver_id) }));
}

async function renderMembers() {
  title.textContent = "👥 الأصدقاء وطلبات الصداقة";
  content.replaceChildren();
  const loading = note("جاري تحميل الأصدقاء...");
  content.append(loading);

  let user;
  try {
    user = await currentUser();
  } catch (e) {
    content.replaceChildren(
      sectionHeading("🔐 تسجيل الدخول مطلوب"),
      note(e.message || "سجل دخولك من صفحة الحساب ثم ارجع للغرفة.")
    );
    return;
  }

  const searchBox = card();
  searchBox.append(sectionHeading("🔎 البحث برقم العضوية"));
  searchBox.append(note("اكتب رقم العضوية فقط من غير DS."));
  const input = el("input");
  input.type = "text";
  input.inputMode = "text";
  input.autocomplete = "off";
  input.placeholder = "مثال: 46EDC930";
  input.maxLength = 32;
  input.style.cssText = "width:100%;padding:11px;border-radius:10px;border:1px solid #74419a;background:#10071d;color:#fff;margin:5px 0";
  const resultBox = el("div");
  const searchButton = action("بحث عن العضو", async () => {
    const memberNumber = cleanId(input.value);
    resultBox.replaceChildren();
    if (!memberNumber || !/^[A-Z0-9]+$/.test(memberNumber)) {
      resultBox.append(note("اكتب رقم العضوية بشكل صحيح (حروف وأرقام فقط)."));
      return;
    }
    setBusy(searchButton, true);
    try {
      // Existing public IDs are stored with the DS prefix; the user enters the suffix only.
      const { data: profile, error } = await supabase.from("profiles")
        .select("id,public_id,display_name")
        .ilike("public_id", "DS" + memberNumber)
        .maybeSingle();
      if (error) throw error;
      if (!profile) {
        resultBox.append(note("مش لاقيين عضو بالرقم ده. راجع رقم العضوية وجرب تاني."));
        return;
      }
      if (profile.id === user.id) {
        resultBox.append(note("ده رقم عضويتك أنت 😊"));
        return;
      }
      const [friends, incoming, outgoing] = await Promise.all([
        loadFriends(user), loadRequests(user, "in"), loadRequests(user, "out")
      ]);
      const alreadyFriend = friends.some(p => p.id === profile.id);
      const alreadySent = outgoing.some(r => r.receiver_id === profile.id);
      const alreadyReceived = incoming.some(r => r.sender_id === profile.id);
      const resultCard = card();
      resultCard.append(el("b", "", "👤 " + displayName(profile)));
      resultCard.append(note("رقم العضوية: " + shownId(profile.public_id)));
      if (alreadyFriend) resultCard.append(note("💜 العضو ده موجود في أصدقائك."));
      else if (alreadySent) resultCard.append(note("⏳ أنت بعت طلب صداقة للعضو ده بالفعل."));
      else if (alreadyReceived) resultCard.append(note("📨 العضو بعتلك طلب صداقة؛ هتلاقيه في الطلبات الواردة."));
      else {
        const send = action("إرسال طلب صداقة", async () => {
          setBusy(send, true);
          try {
            const { data: newRequest, error: insertError } = await supabase.from("friend_requests").insert({
              sender_id: user.id, receiver_id: profile.id, status: "pending"
            }).select("id").single();
            if (insertError) throw insertError;
            send.textContent = "تم إرسال الطلب ❤️";
            send.disabled = true;
            resultBox.append(note("وصل طلب الصداقة للحساب التاني."));
            await notifyFriendRequest(newRequest.id);
          } catch (e) {
            send.disabled = false;
            send.textContent = "إرسال طلب صداقة";
            resultBox.append(note("ماقدرناش نبعت الطلب: " + (e.message || "حاول تاني.")));
          }
        });
        resultCard.append(send);
      }
      resultBox.append(resultCard);
    } catch (e) {
      resultBox.append(note("حصل خطأ أثناء البحث: " + (e.message || "حاول تاني.")));
    } finally {
      setBusy(searchButton, false, "بحث عن العضو");
    }
  });
  searchBox.append(input, searchButton, resultBox);
  content.replaceChildren(searchBox);

  const incomingCard = card();
  incomingCard.append(sectionHeading("📨 طلبات الصداقة الواردة"));
  const outgoingCard = card();
  outgoingCard.append(sectionHeading("📤 الطلبات المرسلة"));
  const friendsCard = card();
  friendsCard.append(sectionHeading("💜 أصدقائي"));
  content.append(incomingCard, outgoingCard, friendsCard);

  try {
    const [incoming, outgoing, friends] = await Promise.all([
      loadRequests(user, "in"), loadRequests(user, "out"), loadFriends(user)
    ]);

    if (!incoming.length) incomingCard.append(note("مفيش طلبات واردة حاليًا."));
    for (const request of incoming) {
      const row = el("div", "nav-row");
      const label = el("span", "", "👤 " + displayName(request.person) + " • " + shownId(request.person?.public_id));
      const accept = action("قبول", async () => {
        setBusy(accept, true);
        try {
          const { error } = await supabase.from("friend_requests")
            .update({ status: "accepted" }).eq("id", request.id).eq("status", "pending");
          if (error) throw error;
          await renderMembers();
        } catch (e) {
          setBusy(accept, false, "قبول");
          row.append(note("تعذر قبول الطلب: " + (e.message || "حاول تاني.")));
        }
      });
      const reject = action("رفض", async () => {
        setBusy(reject, true);
        try {
          const { error } = await supabase.from("friend_requests")
            .update({ status: "rejected" }).eq("id", request.id).eq("status", "pending");
          if (error) throw error;
          await renderMembers();
        } catch (e) {
          setBusy(reject, false, "رفض");
          row.append(note("تعذر رفض الطلب: " + (e.message || "حاول تاني.")));
        }
      });
      row.append(label, accept, reject);
      incomingCard.append(row);
    }

    if (!outgoing.length) outgoingCard.append(note("مفيش طلبات مرسلة."));
    for (const request of outgoing) {
      outgoingCard.append(el("div", "nav-row", "⏳ " + displayName(request.person) + " • " + shownId(request.person?.public_id)));
    }

    if (!friends.length) friendsCard.append(note("لسه مفيش أصدقاء. ابحث برقم العضوية وابدأ بإرسال طلب."));
    for (const friend of friends) {
      friendsCard.append(el("div", "nav-row", "💜 " + displayName(friend) + " • " + shownId(friend.public_id)));
    }
  } catch (e) {
    content.append(note("تعذر تحميل بيانات الأصدقاء: " + (e.message || "راجع الاتصال وقواعد قاعدة البيانات.")));
  }
}

// Capture the Members tap before room.html's local-only handler runs.
if (membersButton) {
  membersButton.addEventListener("click", (event) => {
    event.preventDefault();
    event.stopImmediatePropagation();
    document.querySelectorAll(".bottom button").forEach(b => b.classList.toggle("active", b === membersButton));
    overlay.classList.add("show");
    renderMembers();
  }, true);
}
