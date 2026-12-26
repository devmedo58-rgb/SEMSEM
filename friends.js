// SemsemA Chat - Friends + Profiles module
// Add before </body> in room.html: <script type="module" src="./friends.js"></script>
import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm";

const SUPABASE_URL = "https://phjqluxvybldyfeqekaw.supabase.co";
const SUPABASE_KEY = "sb_publishable_slWw4keLmF4A3DeoRyyZbA_FD2p0RAK";
const supabase = createClient(SUPABASE_URL, SUPABASE_KEY);
const overlay = document.getElementById("navOverlay");
const content = document.getElementById("navContent");
const title = document.getElementById("navTitle");
const membersButton = document.querySelector('.bottom button[data-tab="members"]');

const el = (tag, cls, txt) => { const n = document.createElement(tag); if (cls) n.className = cls; if (txt !== undefined) n.textContent = txt; return n; };
const card = () => el("section", "nav-card");
const note = txt => el("p", "nav-muted", txt);
const action = (txt, fn) => { const b = el("button", "", txt); b.type = "button"; b.addEventListener("click", fn); return b; };
const shownId = id => { const raw=String(id||""); return raw.length>4?raw.replace(/^DS/i,""):raw; };
const cleanId = id => { const raw=String(id||"").trim().replace(/\s+/g,"").toUpperCase(); return raw.length>4?raw.replace(/^DS/,""):raw; };
const displayName = p => p?.display_name || ("عضو " + shownId(p?.public_id));
const safeUrl = value => { try { const u = new URL(String(value || "")); return ["https:", "http:"].includes(u.protocol) ? u.href : ""; } catch { return ""; } };

function addStyles() {
  if (document.getElementById("semsema-profile-style")) return;
  const s = document.createElement("style"); s.id = "semsema-profile-style";
  s.textContent = `
  .sp-person{display:flex;align-items:center;gap:10px;min-width:0;flex:1;text-align:right;background:transparent;color:inherit;border:0;padding:5px;}
  .sp-avatar{width:48px;height:48px;flex:0 0 48px;border-radius:50%;object-fit:cover;background:#29133e;border:2px solid #a45bd5;display:grid;place-items:center;color:#fff;font-weight:bold;}
  .sp-person-name{display:block;font-weight:700;overflow-wrap:anywhere}.sp-sub{display:block;font-size:12px;opacity:.75;margin-top:3px}
  .sp-profile{text-align:center;padding:16px}.sp-profile .sp-avatar{width:104px;height:104px;margin:0 auto 10px;display:grid;font-size:30px}
  .sp-bio{white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.7;margin:12px 0}
  .sp-actions{display:flex;gap:8px;justify-content:center;flex-wrap:wrap;margin-top:12px}
  .sp-actions button,.sp-person-action{border:0;border-radius:12px;padding:9px 13px;color:#fff;background:linear-gradient(135deg,#9222dc,#53118a)}
  .sp-field{display:block;width:100%;box-sizing:border-box;margin:7px 0 12px;padding:11px;border-radius:10px;border:1px solid #74419a;background:#10071d;color:#fff}
  .sp-row{display:flex;align-items:center;gap:8px;padding:8px 0;border-bottom:1px solid #42245c}.sp-row>button:last-child{flex-shrink:0}
  `; document.head.append(s);
}
async function currentUser() { const { data, error } = await supabase.auth.getUser(); if (error) throw error; if (!data.user) throw new Error("لازم تسجل دخولك الأول من صفحة الحساب."); return data.user; }
async function getMyProfile(user) {
  const { data, error } = await supabase.from("semsema_public_profiles").select("id,public_id,special_id,has_special_id,display_name,avatar_url,bio").eq("id", user.id).maybeSingle();
  if (error) throw error; return data || { id:user.id, public_id:"", display_name:"", avatar_url:"", bio:"" };
}
async function notifyFriendRequest(requestId) {
  try { const { data:s, error:se } = await supabase.auth.getSession(); if (se) throw se; const token=s.session?.access_token; if(!token) throw new Error("جلسة تسجيل الدخول غير موجودة");
    const { data, error } = await supabase.functions.invoke("send-push", { body:{friend_request_id:String(requestId)}, headers:{Authorization:`Bearer ${token}`} });
    if(error) throw error; if(data?.error) throw new Error(data.error); console.log("Friend request push result:",data);
  } catch(e) { console.warn("Friend request notification could not be sent:",e); }
}
function sectionHeading(txt) { return el("h3", "", txt); }
function setBusy(button,busy,label) { button.disabled=busy; if(busy) button.textContent="جاري التنفيذ..."; else if(label) button.textContent=label; }
function personButton(p) {
  const b=el("button","sp-person"); b.type="button";
  const avatarUrl=safeUrl(p?.avatar_url);
  let avatarNode; if(avatarUrl){avatarNode=el("img","sp-avatar");avatarNode.alt="";avatarNode.src=avatarUrl;}else{avatarNode=el("span","sp-avatar","👤");}
  const words=el("span"); words.append(el("span","sp-person-name",displayName(p)),el("span","sp-sub","رقم العضوية: "+shownId(p?.public_id)));
  b.append(avatarNode,words); b.addEventListener("click",()=>showProfile(p).catch(e=>alert("تعذر فتح الملف الشخصي: "+e.message))); return b;
}
async function loadFriends(user) {
  const {data,error}=await supabase.from("friends").select("user_id,friend_id").or(`user_id.eq.${user.id},friend_id.eq.${user.id}`); if(error) throw error;
  const ids=[...new Set((data||[]).map(r=>r.user_id===user.id?r.friend_id:r.user_id))]; if(!ids.length)return[];
  const result=await supabase.from("semsema_public_profiles").select("id,public_id,special_id,has_special_id,display_name,avatar_url,bio").in("id",ids); if(result.error)throw result.error; return result.data||[];
}
async function getFollowStats(userId, viewerId) {
  const [{count:followers,error:e1},{count:following,error:e2},{data:relation,error:e3}] = await Promise.all([
    supabase.from("user_follows").select("*",{count:"exact",head:true}).eq("followed_id",userId),
    supabase.from("user_follows").select("*",{count:"exact",head:true}).eq("follower_id",userId),
    viewerId&&viewerId!==userId ? supabase.from("user_follows").select("follower_id").eq("follower_id",viewerId).eq("followed_id",userId).maybeSingle() : Promise.resolve({data:null,error:null})
  ]);
  if(e1||e2||e3) throw (e1||e2||e3);
  return {followers:followers||0,following:following||0,isFollowing:!!relation};
}
async function loadFollowPeople(userId, mode) {
  const column=mode==="followers"?"followed_id":"follower_id";
  const other=mode==="followers"?"follower_id":"followed_id";
  const {data,error}=await supabase.from("user_follows").select(other).eq(column,userId).order("created_at",{ascending:false});
  if(error) throw error;
  const ids=[...new Set((data||[]).map(r=>r[other]))];
  if(!ids.length)return[];
  const result=await supabase.from("semsema_public_profiles").select("id,public_id,special_id,has_special_id,display_name,avatar_url,bio").in("id",ids);
  if(result.error)throw result.error;
  const byId=new Map((result.data||[]).map(p=>[p.id,p]));
  return ids.map(id=>byId.get(id)).filter(Boolean);
}
async function showFollowList(person,mode) {
  content.replaceChildren(); title.textContent=mode==="followers"?"👥 المتابعون":"💜 يتابعهم";
  const panel=card(); panel.append(sectionHeading(mode==="followers"?"👥 الناس اللي بتتابع العضو":"💜 الأعضاء اللي بيتابعهم"));
  try { const people=await loadFollowPeople(person.id,mode); if(!people.length)panel.append(note("القائمة لسه فاضية."));
    for(const p of people)panel.append(personButton(p));
  } catch(e){panel.append(note("تعذر تحميل القائمة: "+e.message));}
  panel.append(action("↩ رجوع للملف الشخصي",()=>showProfile(person)));content.append(panel);
}
async function loadRequests(user,direction) {
  const field=direction==="in"?"receiver_id":"sender_id";
  const {data,error}=await supabase.from("friend_requests").select("id,sender_id,receiver_id,status,created_at").eq(field,user.id).eq("status","pending").order("created_at",{ascending:false}); if(error)throw error;
  const ids=[...new Set((data||[]).map(r=>direction==="in"?r.sender_id:r.receiver_id))]; let profiles=[];
  if(ids.length){const result=await supabase.from("semsema_public_profiles").select("id,public_id,special_id,has_special_id,display_name,avatar_url,bio").in("id",ids);if(result.error)throw result.error;profiles=result.data||[];}
  const byId=new Map(profiles.map(p=>[p.id,p])); return(data||[]).map(r=>({...r,person:byId.get(direction==="in"?r.sender_id:r.receiver_id)}));
}
async function sendFriendRequest(target,user,button,feedback) {
  setBusy(button,true);
  try { const {data,error}=await supabase.from("friend_requests").insert({sender_id:user.id,receiver_id:target.id,status:"pending"}).select("id").single(); if(error)throw error;
    setBusy(button,false,"تم إرسال الطلب ❤️");button.disabled=true; if(feedback)feedback.append(note("وصل طلب الصداقة للحساب التاني.")); await notifyFriendRequest(data.id);
  } catch(e){setBusy(button,false,"إرسال طلب صداقة");if(feedback)feedback.append(note("ماقدرناش نبعت الطلب: "+(e.message||"حاول تاني.")));}
}
function openPrivateChat(p) {
  document.dispatchEvent(new CustomEvent("semsema:open-private-chat",{detail:{friend:{id:p.id,public_id:p.public_id,display_name:p.display_name}}}));
}
async function showProfile(person) {
  const user=await currentUser();
  const {data:profile,error}=await supabase.from("semsema_public_profiles").select("id,public_id,special_id,has_special_id,display_name,avatar_url,bio").eq("id",person.id).maybeSingle(); if(error)throw error;
  const p=profile||person; const own=p.id===user.id; const followStats=await getFollowStats(p.id,user.id);
  if(!own){try{const {error:visitError}=await supabase.from("profile_visits").insert({profile_id:p.id,visitor_id:user.id});if(visitError)console.warn("Profile visit could not be recorded:",visitError);}catch(visitError){console.warn("Profile visit could not be recorded:",visitError);}}
  content.replaceChildren(); title.textContent="👤 الملف الشخصي";
  const panel=card(); panel.classList.add("sp-profile");
  const avatar=safeUrl(p.avatar_url); if(avatar){const im=el("img","sp-avatar");im.src=avatar;im.alt="الصورة الشخصية";panel.append(im);}else panel.append(el("div","sp-avatar","👤"));
  const idLabel=p.special_id?("Special ID: "+p.special_id+" · Original ID: "+shownId(p.public_id)):p.has_special_id?("Special ID: "+shownId(p.public_id)):("رقم العضوية: "+shownId(p.public_id));
  panel.append(sectionHeading(displayName(p)),note(idLabel));
  panel.append(el("div","sp-bio",p.bio?.trim()||"لا توجد نبذة شخصية حتى الآن."));
  const stats=el("div","sp-actions"); stats.append(action("👥 المتابعون: "+followStats.followers,()=>showFollowList(p,"followers")),action("💜 يتابع: "+followStats.following,()=>showFollowList(p,"following"))); panel.append(stats);
  const buttons=el("div","sp-actions");
  if(own){buttons.append(action("✏️ تعديل ملفي الشخصي",()=>editMyProfile(user,p)));}
  else {
    const followButton=action(followStats.isFollowing?"💜 إلغاء المتابعة":"➕ متابعة",async()=>{setBusy(followButton,true);try{if(followStats.isFollowing){const {error}=await supabase.from("user_follows").delete().eq("follower_id",user.id).eq("followed_id",p.id);if(error)throw error;}else{const {error}=await supabase.from("user_follows").insert({follower_id:user.id,followed_id:p.id});if(error)throw error;}await showProfile(p);}catch(e){setBusy(followButton,false,followStats.isFollowing?"💜 إلغاء المتابعة":"➕ متابعة");panel.append(note("تعذر تحديث المتابعة: "+e.message));}});buttons.append(followButton);
    const [friends,incoming,outgoing]=await Promise.all([loadFriends(user),loadRequests(user,"in"),loadRequests(user,"out")]);
    if(friends.some(x=>x.id===p.id)) buttons.append(action("💬 مراسلة",()=>openPrivateChat(p)),action("💜 صديق بالفعل",()=>{}));
    else if(outgoing.some(x=>x.receiver_id===p.id)) buttons.append(action("⏳ تم إرسال طلب الصداقة",()=>{}));
    else if(incoming.some(x=>x.sender_id===p.id)) buttons.append(action("📨 عندك طلب صداقة منه",()=>renderMembers()));
    else {const add=action("➕ إضافة صديق",()=>sendFriendRequest(p,user,add,panel));buttons.append(add);}
  }
  buttons.append(action("↩ رجوع",()=>renderMembers())); panel.append(buttons); content.append(panel);
}
async function editMyProfile(user,profile) {
  content.replaceChildren(); title.textContent="✏️ تعديل الملف الشخصي";
  const panel=card();
  panel.append(sectionHeading("بيانات ملفك الشخصي"),note("اختار صورة من موبايلك (حتى 10 ميجابايت)، أو استخدم رابط صورة مباشر."));
  const nameLabel=el("label","","الاسم الظاهر"); const name=el("input","sp-field");name.value=profile.display_name||"";name.maxLength=40;name.placeholder="اسمك في SemsemA";
  const imageLabel=el("label","","اختيار صورة من الهاتف");
  const fileInput=el("input","sp-field");fileInput.type="file";fileInput.accept="image/jpeg,image/png,image/webp,image/gif";
  const preview=el("img","sp-avatar");preview.alt="معاينة الصورة";preview.style.cssText="width:92px;height:92px;display:block;margin:8px auto;object-fit:cover";
  const currentAvatar=safeUrl(profile.avatar_url); if(currentAvatar) preview.src=currentAvatar; else preview.style.display="none";
  let previewObjectUrl="";
  fileInput.addEventListener("change",()=>{
    const file=fileInput.files?.[0];
    if(previewObjectUrl) URL.revokeObjectURL(previewObjectUrl);
    previewObjectUrl="";
    if(!file){if(currentAvatar){preview.src=currentAvatar;preview.style.display="block";}else preview.style.display="none";return;}
    if(!["image/jpeg","image/png","image/webp","image/gif"].includes(file.type)||file.size>10*1024*1024){
      fileInput.value="";alert("اختار صورة JPG أو PNG أو WEBP أو GIF، وحجمها لا يزيد عن 10 ميجابايت.");
      if(currentAvatar){preview.src=currentAvatar;preview.style.display="block";}else preview.style.display="none";return;
    }
    previewObjectUrl=URL.createObjectURL(file);preview.src=previewObjectUrl;preview.style.display="block";
  });
  const imageLabel2=el("label","","أو رابط الصورة (اختياري)");const avatar=el("input","sp-field");avatar.type="url";avatar.value=profile.avatar_url||"";avatar.placeholder="https://example.com/photo.jpg";
  const bioLabel=el("label","","النبذة الشخصية");const bio=el("textarea","sp-field");bio.value=profile.bio||"";bio.maxLength=250;bio.rows=4;bio.placeholder="اكتب نبذة بسيطة عنك...";
  const save=action("💾 حفظ التعديلات",async()=>{
    const selectedFile=fileInput.files?.[0];const image=avatar.value.trim();
    if(!selectedFile&&image&&!safeUrl(image)){panel.append(note("رابط الصورة غير صحيح. استخدم رابط http أو https."));return;}
    if(selectedFile&&(!["image/jpeg","image/png","image/webp","image/gif"].includes(selectedFile.type)||selectedFile.size>10*1024*1024)){panel.append(note("الصورة لازم تكون JPG أو PNG أو WEBP أو GIF وحجمها حتى 10 ميجابايت."));return;}
    setBusy(save,true);
    try{
      let avatarUrl=image||null;
      if(selectedFile){
        save.textContent="جاري رفع الصورة...";
        const ext=({"image/jpeg":"jpg","image/png":"png","image/webp":"webp","image/gif":"gif"})[selectedFile.type];
        const path=`${user.id}/${Date.now()}-${Math.random().toString(36).slice(2,10)}.${ext}`;
        const {error:uploadError}=await supabase.storage.from("avatars").upload(path,selectedFile,{cacheControl:"3600",contentType:selectedFile.type,upsert:false});
        if(uploadError)throw uploadError;
        const {data:publicData}=supabase.storage.from("avatars").getPublicUrl(path);
        avatarUrl=publicData.publicUrl;
      }
      save.textContent="جاري حفظ الملف...";
      const updated={display_name:name.value.trim()||null,avatar_url:avatarUrl,bio:bio.value.trim()||null};
      const {error}=await supabase.from("profiles").update(updated).eq("id",user.id);if(error)throw error;
      if(previewObjectUrl)URL.revokeObjectURL(previewObjectUrl);
      await showProfile({...profile,...updated});
    }catch(e){setBusy(save,false,"💾 حفظ التعديلات");panel.append(note("تعذر حفظ الصورة أو البيانات: "+(e.message||"حاول تاني")));}
  });
  panel.append(nameLabel,name,imageLabel,fileInput,preview,imageLabel2,avatar,bioLabel,bio,save,action("إلغاء",()=>showProfile(profile)));
  content.append(panel);
}
async function renderMembers() {
  title.textContent="👥 الأصدقاء وطلبات الصداقة";content.replaceChildren(note("جاري تحميل الأصدقاء..."));
  let user;try{user=await currentUser();}catch(e){content.replaceChildren(sectionHeading("🔐 تسجيل الدخول مطلوب"),note(e.message));return;}
  try {
    const me=await getMyProfile(user);const mine=card();mine.append(sectionHeading("👤 ملفي الشخصي"),personButton(me),action("✏️ تعديل الملف الشخصي",()=>editMyProfile(user,me)));content.replaceChildren(mine);
    const searchBox=card();searchBox.append(sectionHeading("🔎 البحث برقم العضوية"),note("اكتب رقم العضوية أو Special ID."));
    const input=el("input","sp-field");input.type="text";input.inputMode="text";input.autocomplete="off";input.placeholder="مثال: 1234 أو ABCD";input.maxLength=32;
    const resultBox=el("div");const searchButton=action("بحث عن العضو",async()=>{const memberNumber=cleanId(input.value);resultBox.replaceChildren();if(!memberNumber||!/^[A-Z0-9]+$/.test(memberNumber)){resultBox.append(note("اكتب رقم العضوية بشكل صحيح (حروف وأرقام فقط)."));return;}
      setBusy(searchButton,true);try{let {data:p,error}=await supabase.from("semsema_public_profiles").select("id,public_id,special_id,has_special_id,display_name,avatar_url,bio").eq("public_id",memberNumber).maybeSingle();if(error)throw error;if(!p&&memberNumber.length>4){const retry=await supabase.from("semsema_public_profiles").select("id,public_id,special_id,has_special_id,display_name,avatar_url,bio").eq("public_id","DS"+memberNumber).maybeSingle();if(retry.error)throw retry.error;p=retry.data;}if(!p){resultBox.append(note("مش لاقيين عضو بالرقم ده. راجع رقم العضوية وجرب تاني."));return;}
        if(p.id===user.id){resultBox.append(note("ده رقم عضويتك أنت 😊"));return;}const [friends,incoming,outgoing]=await Promise.all([loadFriends(user),loadRequests(user,"in"),loadRequests(user,"out")]);
        const box=card();box.append(personButton(p),action("👁 عرض الملف الشخصي",()=>showProfile(p)));if(friends.some(x=>x.id===p.id))box.append(note("💜 العضو ده موجود في أصدقائك."));else if(outgoing.some(x=>x.receiver_id===p.id))box.append(note("⏳ أنت بعت طلب صداقة للعضو ده بالفعل."));else if(incoming.some(x=>x.sender_id===p.id))box.append(note("📨 العضو بعتلك طلب صداقة؛ هتلاقيه في الطلبات الواردة."));else{const add=action("إرسال طلب صداقة",()=>sendFriendRequest(p,user,add,box));box.append(add);}resultBox.append(box);
      }catch(e){resultBox.append(note("حصل خطأ أثناء البحث: "+(e.message||"حاول تاني.")));}finally{setBusy(searchButton,false,"بحث عن العضو");}});
    searchBox.append(input,searchButton,resultBox);content.append(searchBox);
    const incomingCard=card(),outgoingCard=card(),friendsCard=card();incomingCard.append(sectionHeading("📨 طلبات الصداقة الواردة"));outgoingCard.append(sectionHeading("📤 الطلبات المرسلة"));friendsCard.append(sectionHeading("💜 أصدقائي"));content.append(incomingCard,outgoingCard,friendsCard);
    const [incoming,outgoing,friends]=await Promise.all([loadRequests(user,"in"),loadRequests(user,"out"),loadFriends(user)]);
    if(!incoming.length)incomingCard.append(note("مفيش طلبات واردة حاليًا."));for(const req of incoming){const row=el("div","sp-row");row.append(personButton(req.person));const accept=action("قبول",async()=>{setBusy(accept,true);try{const {error}=await supabase.from("friend_requests").update({status:"accepted"}).eq("id",req.id).eq("status","pending");if(error)throw error;await renderMembers();}catch(e){setBusy(accept,false,"قبول");row.append(note("تعذر قبول الطلب: "+e.message));}});const reject=action("رفض",async()=>{setBusy(reject,true);try{const {error}=await supabase.from("friend_requests").update({status:"rejected"}).eq("id",req.id).eq("status","pending");if(error)throw error;await renderMembers();}catch(e){setBusy(reject,false,"رفض");row.append(note("تعذر رفض الطلب: "+e.message));}});row.append(accept,reject);incomingCard.append(row);}
    if(!outgoing.length)outgoingCard.append(note("مفيش طلبات مرسلة."));for(const req of outgoing){const row=el("div","sp-row");row.append(personButton(req.person),note("⏳ في انتظار القبول"));outgoingCard.append(row);}
    if(!friends.length)friendsCard.append(note("لسه مفيش أصدقاء. ابحث برقم العضوية وابدأ بإرسال طلب."));for(const friend of friends){const row=el("div","sp-row");row.append(personButton(friend),action("💬 مراسلة",()=>openPrivateChat(friend)));friendsCard.append(row);}
  }catch(e){content.append(note("تعذر تحميل بيانات الأصدقاء: "+(e.message||"راجع الاتصال وقواعد قاعدة البيانات.")));}
}
addStyles();
if(membersButton&&overlay&&content&&title){membersButton.addEventListener("click",event=>{event.preventDefault();event.stopImmediatePropagation();document.querySelectorAll(".bottom button").forEach(b=>b.classList.toggle("active",b===membersButton));overlay.classList.add("show");renderMembers();},true);}
