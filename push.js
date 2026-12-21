// SemsemA Chat - Unified browser push notifications
const SUPABASE_URL = "https://phjqluxvybldyfeqekaw.supabase.co";
const SUPABASE_KEY = "sb_publishable_slWw4keLmF4A3DeoRyyZbA_FD2p0RAK";
const VAPID_PUBLIC_KEY = "BMTUZqMMBbmYPYWP2NRlKnTBohYOJHh6L8msjoNFD28Rhi62NFU5HMCvfEVz4Gt8aOaZEYunrlVwX1m4H75cLes";
const SW_URL = "/SEMSEM/sw.js";
const SW_SCOPE = "/SEMSEM/";

let pushClientPromise;
function getPushClient() {
  if (!pushClientPromise) {
    pushClientPromise = import("https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm")
      .then(({ createClient }) => createClient(SUPABASE_URL, SUPABASE_KEY));
  }
  return pushClientPromise;
}
function urlBase64ToUint8Array(value) {
  const padding = "=".repeat((4 - value.length % 4) % 4);
  const base64 = (value + padding).replace(/-/g, "+").replace(/_/g, "/");
  const raw = atob(base64);
  return Uint8Array.from([...raw].map((char) => char.charCodeAt(0)));
}
function showStatus(message, isError = false) {
  let box = document.getElementById("semsema-push-status");
  if (!box) {
    box = document.createElement("div");
    box.id = "semsema-push-status";
    Object.assign(box.style, {
      position: "fixed", bottom: "86px", left: "12px", right: "12px", zIndex: "99999",
      padding: "12px 14px", borderRadius: "12px", textAlign: "center",
      color: "#fff", background: "#24113b", border: "1px solid #a020ff",
      font: "14px Arial,sans-serif", boxShadow: "0 4px 18px #0008"
    });
    document.body.appendChild(box);
  }
  box.textContent = message;
  box.style.borderColor = isError ? "#ff6b6b" : "#a020ff";
  clearTimeout(box._hideTimer);
  box._hideTimer = setTimeout(() => box.remove(), 5500);
}
async function getRegistration() {
  if (!("serviceWorker" in navigator) || !("PushManager" in window)) {
    throw new Error("المتصفح لا يدعم الإشعارات على هذا الجهاز");
  }
  const registration = await navigator.serviceWorker.register(SW_URL, { scope: SW_SCOPE });
  await navigator.serviceWorker.ready;
  return registration;
}
async function saveSubscriptionForUser(supabase, subscription) {
  const sub = subscription.toJSON();
  if (!sub.endpoint || !sub.keys?.p256dh || !sub.keys?.auth) {
    throw new Error("بيانات اشتراك الإشعارات غير مكتملة");
  }
  const { error } = await supabase.rpc("register_push_subscription", {
    p_endpoint: sub.endpoint,
    p_p256dh: sub.keys.p256dh,
    p_auth: sub.keys.auth
  });
  if (error) throw error;
}
function setPushButtonState(active) {
  document.querySelectorAll("#semsema-enable-push").forEach((button) => {
    button.setAttribute("aria-label", active ? "الإشعارات مفعّلة" : "تفعيل الإشعارات");
    button.title = active ? "الإشعارات مفعّلة على الجهاز ده" : "تفعيل إشعارات SemsemA";
    button.textContent = active ? "🔔 ✓" : "🔔";
  });
}
async function syncExistingSubscription(session) {
  if (!("Notification" in window) || Notification.permission !== "granted") {
    setPushButtonState(false);
    return false;
  }
  try {
    const registration = await getRegistration();
    const subscription = await registration.pushManager.getSubscription();
    if (!subscription) {
      setPushButtonState(false);
      return false;
    }
    // The browser permission and device subscription survive page reloads.
    // Reflect that immediately; server-account sync can finish when auth restores.
    setPushButtonState(true);
    if (!session?.user?.id) return true;
    const supabase = await getPushClient();
    await saveSubscriptionForUser(supabase, subscription);
    return true;
  } catch (error) {
    console.warn("Existing push subscription sync failed:", error);
    return false;
  }
}
async function enablePush() {
  showStatus("جاري تفعيل الإشعارات...");
  const buttons = [...document.querySelectorAll("#semsema-enable-push")];
  buttons.forEach((button) => { button.disabled = true; });
  try {
    const supabase = await getPushClient();
    const { data: { user }, error: userError } = await supabase.auth.getUser();
    if (userError || !user) throw new Error("سجّل دخولك الأول علشان نفعّل الإشعارات");
    if (!("Notification" in window)) throw new Error("الإشعارات غير مدعومة في المتصفح ده");
    const permission = await Notification.requestPermission();
    if (permission !== "granted") throw new Error("لازم تسمح بالإشعارات من إعدادات Chrome");
    const registration = await getRegistration();
    let subscription = await registration.pushManager.getSubscription();
    if (!subscription) {
      subscription = await registration.pushManager.subscribe({
        userVisibleOnly: true,
        applicationServerKey: urlBase64ToUint8Array(VAPID_PUBLIC_KEY)
      });
    }
    await saveSubscriptionForUser(supabase, subscription);
    showStatus("تم تفعيل إشعارات SemsemA Chat على الجهاز ده بنجاح ❤️");
    buttons.forEach((button) => {
      button.setAttribute("aria-label", "الإشعارات مفعّلة");
      button.title = "الإشعارات مفعّلة";
      const label = button.querySelector("span");
      if (label) label.textContent = "الإشعارات مفعّلة ✓";
      else button.textContent = "🔔 ✓";
    });
  } catch (error) {
    showStatus(error?.message || "حصلت مشكلة أثناء تفعيل الإشعارات", true);
  } finally {
    buttons.forEach((button) => { button.disabled = false; });
  }
}
function addPushButton() {
  document.querySelectorAll("#semsema-enable-push").forEach((button) => {
    if (button.dataset.pushBound === "1") return;
    button.dataset.pushBound = "1";
    button.addEventListener("click", enablePush);
  });
}
async function initializePushSync() {
  try {
    // Restore the device's saved push subscription on every app/page launch.
    await syncExistingSubscription(null);
    const supabase = await getPushClient();
    const syncFromSession = async () => {
      const { data } = await supabase.auth.getSession();
      await syncExistingSubscription(data?.session);
    };
    await syncFromSession();
    supabase.auth.onAuthStateChange((_event, session) => {
      setTimeout(() => syncExistingSubscription(session), 0);
    });
    // Retry after the browser restores its persisted login/session.
    setTimeout(syncFromSession, 1200);
    setTimeout(syncFromSession, 3500);
    window.addEventListener("pageshow", syncFromSession);
    document.addEventListener("visibilitychange", () => {
      if (document.visibilityState === "visible") syncFromSession();
    });
  } catch (error) {
    console.warn("Push notification initialization failed:", error);
  }
}
if (document.readyState === "loading") {
  document.addEventListener("DOMContentLoaded", addPushButton, { once: true });
} else {
  addPushButton();
}
initializePushSync();
