// SemsemA Chat - Enable browser push notifications
import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm";

const SUPABASE_URL = "https://phjqluxvybldyfeqekaw.supabase.co";
const SUPABASE_KEY = "sb_publishable_slWw4keLmF4A3DeoRyyZbA_FD2p0RAK";
const VAPID_PUBLIC_KEY = "BMTUZqMMBbmYPYWP2NRlKnTBohYOJHh6L8msjoNFD28Rhi62NFU5HMCvfEVz4Gt8aOaZEYunrlVwX1m4H75cLes";
const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);

function urlBase64ToUint8Array(value) {
  const padding = '='.repeat((4 - value.length % 4) % 4);
  const base64 = (value + padding).replace(/-/g, '+').replace(/_/g, '/');
  const raw = atob(base64);
  return Uint8Array.from([...raw].map((char) => char.charCodeAt(0)));
}

function showStatus(message, isError = false) {
  let box = document.getElementById('semsema-push-status');
  if (!box) {
    box = document.createElement('div');
    box.id = 'semsema-push-status';
    Object.assign(box.style, {
      position: 'fixed', bottom: '86px', left: '12px', right: '12px', zIndex: '99999',
      padding: '12px 14px', borderRadius: '12px', textAlign: 'center',
      color: '#fff', background: '#24113b', border: '1px solid #a020ff',
      font: '14px Arial,sans-serif', boxShadow: '0 4px 18px #0008'
    });
    document.body.appendChild(box);
  }
  box.textContent = message;
  box.style.borderColor = isError ? '#ff6b6b' : '#a020ff';
  clearTimeout(box._hideTimer);
  box._hideTimer = setTimeout(() => box.remove(), 5500);
}

async function enablePush() {
  try {
    if (!('serviceWorker' in navigator) || !('PushManager' in window)) {
      throw new Error('المتصفح لا يدعم الإشعارات على هذا الجهاز');
    }
    const { data: { user }, error: userError } = await supabase.auth.getUser();
    if (userError || !user) throw new Error('سجّل دخولك الأول علشان نفعّل الإشعارات');

    const permission = await Notification.requestPermission();
    if (permission !== 'granted') throw new Error('لازم تسمح بالإشعارات من إعدادات Chrome');

    const registration = await navigator.serviceWorker.register('/SEMSEM/sw.js', { scope: '/SEMSEM/' });
    await navigator.serviceWorker.ready;
    let subscription = await registration.pushManager.getSubscription();
    if (!subscription) {
      subscription = await registration.pushManager.subscribe({
        userVisibleOnly: true,
        applicationServerKey: urlBase64ToUint8Array(VAPID_PUBLIC_KEY)
      });
    }

    const sub = subscription.toJSON();
    if (!sub.endpoint || !sub.keys?.p256dh || !sub.keys?.auth) {
      throw new Error('بيانات اشتراك الإشعارات غير مكتملة');
    }

    const { data: oldRows, error: findError } = await supabase
      .from('push_subscriptions').select('id').eq('user_id', user.id).eq('endpoint', sub.endpoint).limit(1);
    if (findError) throw findError;

    const record = { user_id: user.id, endpoint: sub.endpoint, p256dh: sub.keys.p256dh, auth: sub.keys.auth };
    const result = oldRows?.length
      ? await supabase.from('push_subscriptions').update(record).eq('id', oldRows[0].id)
      : await supabase.from('push_subscriptions').insert(record);
    if (result.error) throw result.error;

    showStatus('تم تفعيل إشعارات SemsemA Chat بنجاح ❤️');
    const button = document.getElementById('semsema-enable-push');
    if (button) button.textContent = 'الإشعارات مفعّلة ✓';
  } catch (error) {
    showStatus(error?.message || 'حصلت مشكلة أثناء تفعيل الإشعارات', true);
  }
}

function addPushButton() {
  if (document.getElementById('semsema-enable-push')) return;
  const button = document.createElement('button');
  button.id = 'semsema-enable-push';
  button.type = 'button';
  button.textContent = '🔔 تفعيل الإشعارات';
  Object.assign(button.style, {
    position: 'fixed', bottom: '18px', left: '12px', zIndex: '99998',
    padding: '11px 15px', border: '1px solid #ed42ff', borderRadius: '24px',
    background: 'linear-gradient(135deg,#6f19a8,#a020ff)', color: '#fff',
    fontWeight: '700', fontSize: '13px', boxShadow: '0 3px 14px #0008'
  });
  button.addEventListener('click', enablePush);
  document.body.appendChild(button);
}

if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', addPushButton);
else addPushButton();
