import os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'web', 'legal'))
EMAIL='support@umigo.app'
UPDATED='13 December 2026'
FOOT=f'''<footer><a href="privacy.html">Privacy</a><a href="terms.html">Terms</a><a href="guidelines.html">Community guidelines</a><a href="child-safety.html">Child safety</a><a href="delete-account.html">Delete account</a><a href="support.html">Support</a></footer>'''
def page(fn,title,body,script=''):
    html=f'''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title} · Umigo</title><link rel="stylesheet" href="style.css"></head>
<body><main>
<header><img src="icon.png" alt=""><a href="support.html">Umigo</a></header>
<h1>{title}</h1>
{body}
{FOOT}
</main>{script}</body></html>
'''
    open(fn,'w').write(html)

page('privacy.html','Privacy policy',f'''<p class="muted">Last updated {UPDATED}</p>
<p>Umigo is a live streaming app where people go live, watch lives, chat, send gifts and share reels and posts. This policy explains what we collect, why, who we share it with, how long we keep it and how you can delete it. Contact: <a href="mailto:{EMAIL}">{EMAIL}</a>.</p>
<h2>What we collect</h2>
<table><tr><th>Data</th><th>Why</th></tr>
<tr><td>Name, username, profile photo, bio, birthday (to check you are 18+), gender if you give it</td><td>Your profile and age check</td></tr>
<tr><td>Phone number or email</td><td>Signing in and account recovery</td></tr>
<tr><td>Camera and microphone, only while you are live or using voice typing</td><td>Streaming your live video and audio to viewers in real time</td></tr>
<tr><td>Chat messages, gifts, reels, posts, comments and reports</td><td>Running the service and keeping it safe</td></tr>
<tr><td>Purchase records (coin packs bought through the App Store or Google Play)</td><td>Adding coins to your wallet, refunds and tax records</td></tr>
<tr><td>A random app ID, device type and crash diagnostics</td><td>Keeping your session working and fixing bugs</td></tr></table>
<p>We do not collect your precise location, contacts or photos library, and we do not track you across other companies' apps or websites. We do not sell your data and we do not show third-party ads.</p>
<h2>Lives, recordings and safety checks</h2>
<p>Lives are streamed in real time and are not recorded. To keep lives safe, Umi Guard checks chat text and, every few seconds, a small frame of the live video for nudity. These checks run on the phone or on our own server; frames are not stored. Repeated violations can end a live and ban the account.</p>
<p>Voice typing uses your phone's built-in speech recognition (Apple or Google) to turn speech into chat text. We do not keep the audio.</p>
<h2>Who we share it with</h2>
<ul><li>People in the app see your public profile, your lives and what you post or say in public chats.</li>
<li>Service providers who run Umigo for us under contract: our video streaming servers (LiveKit), cloud hosting (Render, a virtual private server), file storage (Cloudflare R2) and push notifications (Firebase Cloud Messaging).</li>
<li>Apple and Google process your payments; we receive a receipt, not your card or bank details.</li>
<li>Police or courts when the law requires it, or to protect someone from serious harm, including reports to child-safety authorities.</li></ul>
<h2>How long we keep it</h2>
<ul><li>Account data: until you delete your account.</li><li>Chat in lives: not stored after the live ends, except messages attached to a report.</li><li>Reports and bans: up to 1 year after the case is closed.</li><li>Payment records: as long as tax law requires (up to 8 years).</li></ul>
<h2>Your rights and deleting your account</h2>
<p>You can see and edit your profile in the app, and delete your account in <b>Profile &gt; Privacy &amp; safety &gt; Delete account</b>. You can also ask on the web without the app: <a href="delete-account.html">delete my account</a>. You can ask us for a copy of your data or to correct it by writing to <a href="mailto:{EMAIL}">{EMAIL}</a>. Under India's Digital Personal Data Protection Act and the EU GDPR you may also complain to your data protection authority.</p>
<h2>Children</h2>
<p>Umigo is only for people 18 and over. We remove accounts of anyone under 18. See our <a href="child-safety.html">child safety standards</a>.</p>
<h2>Security</h2><p>All traffic is encrypted in transit (HTTPS and WebRTC encryption). Access to our servers is limited to the people who run Umigo.</p>
<h2>Changes</h2><p>We will post changes here and tell you in the app before major changes take effect.</p>
<h2>Contact and grievances</h2><p>Write to <a href="mailto:{EMAIL}">{EMAIL}</a>. We reply within 72 hours and resolve complaints within 15 days.</p>''')

page('terms.html','Terms of use',f'''<p class="muted">Last updated {UPDATED}</p>
<p>By creating an account or using Umigo you agree to these terms and to our <a href="guidelines.html">Community guidelines</a> and <a href="privacy.html">Privacy policy</a>.</p>
<h2>Who can use Umigo</h2><p>You must be 18 or older and allowed to use the app where you live. One person, one account. Keep your login safe; you are responsible for what happens on your account.</p>
<h2>Zero tolerance for objectionable content</h2><p>There is no tolerance for objectionable content or abusive users. You must not post, stream or send nudity or sexual content, content involving minors, hate, harassment, threats, violence, self-harm encouragement, scams, spam or anything illegal. We filter chat and video, act on every report within 24 hours, remove content and ban accounts that break these rules. You can report any live, profile, reel, post or message and block any user.</p>
<h2>Your content</h2><p>You own what you post. You give Umigo a licence to host, stream, show and promote it inside Umigo while it is up. Only post what you have the right to share.</p>
<h2>Coins, gifts and diamonds</h2><ul>
<li>Coins are bought through the App Store or Google Play and can only be used inside Umigo for gifts, paid chats and paid lives. Coins have no cash value, cannot be transferred or cashed out, and are not refunded except where the law or the store's refund policy requires.</li>
<li>When you receive gifts you earn diamonds. Hosts can withdraw diamonds as money under the payout rules shown in the app, after identity and tax checks. We may hold payouts linked to fraud or rule breaking.</li>
<li>Prices are shown by Apple or Google in your local currency, including tax.</li></ul>
<h2>Ending your account</h2><p>You can delete your account at any time in the app or on the <a href="delete-account.html">web</a>. We may suspend or close accounts that break these terms.</p>
<h2>Liability</h2><p>Umigo is provided as is. To the extent the law allows, we are not liable for indirect losses or for what other users say or do. Nothing here limits rights you have under consumer law.</p>
<h2>Apple</h2><p>If you use Umigo on an Apple device, Apple is not responsible for the app or its support, and Apple's standard EULA also applies.</p>
<h2>Law</h2><p>These terms are governed by the laws of India, without limiting consumer rights in your own country.</p>
<h2>Contact</h2><p><a href="mailto:{EMAIL}">{EMAIL}</a></p>''')

page('guidelines.html','Community guidelines',f'''<p class="muted">Last updated {UPDATED}</p>
<p>Umigo is for meeting people, going live and having fun safely. Everyone agrees to these rules when they sign up.</p>
<h2>Not allowed</h2><ul>
<li>Nudity, sexual acts or sexual services, including in private or paid lives</li><li>Anyone under 18 on camera or in the app, and any sexualisation of minors (reported to authorities)</li>
<li>Hate speech, harassment, bullying, threats or doxxing</li><li>Violence, weapons, drugs, self-harm or dangerous challenges</li>
<li>Scams, fake giveaways, asking for money outside the app, sharing phone numbers or payment details</li><li>Spam, impersonation, or AI-generated sexual or non-consensual images of real people</li>
<li>Anything illegal where you or your viewers are</li></ul>
<h2>How we enforce</h2><ul><li>Umi Guard filters chat and checks live video automatically.</li><li>Hosts can mute, remove and ban viewers in their lives.</li>
<li>Anyone can report a live, profile, reel, post or message, and block a user. Our team reviews reports within 24 hours.</li>
<li>Breaking the rules leads to content removal, ending a live, temporary bans or permanent bans.</li></ul>
<p>Questions or appeals: <a href="mailto:{EMAIL}">{EMAIL}</a></p>''')

page('child-safety.html','Child safety standards',f'''<p class="muted">Last updated {UPDATED}</p>
<p>Umigo prohibits child sexual abuse and exploitation (CSAE) and child sexual abuse material (CSAM) of any kind.</p>
<ul><li>Umigo is only for adults 18+. We check age at sign-up and remove accounts of minors.</li>
<li>Users can report a live, profile, reel, post or message in the app, or write to <a href="mailto:{EMAIL}">{EMAIL}</a>.</li>
<li>Reports involving minors are reviewed first, the content is removed and the account is banned.</li>
<li>We report apparent CSAM to the National Center for Missing &amp; Exploited Children (NCMEC) and to Indian authorities through the National Cybercrime Reporting Portal (cybercrime.gov.in), and we comply with applicable child-safety laws.</li></ul>
<p>Child safety point of contact: <a href="mailto:{EMAIL}">{EMAIL}</a></p>''')

page('support.html','Help and support',f'''<p>Need help with your account, a payment, a payout or a safety problem?</p>
<div class="card"><b>Email us:</b> <a href="mailto:{EMAIL}">{EMAIL}</a><br><span class="muted">We reply within 72 hours. For safety issues, also use Report in the app so our team sees it within 24 hours.</span></div>
<h2>Common questions</h2>
<p><b>I bought coins but they did not arrive.</b> Open Buy coins again while online; purchases finish automatically. If they still do not show, email us your Apple or Google order ID.</p>
<p><b>How do I get a refund?</b> Coin purchases are handled by Apple (reportaproblem.apple.com) or Google Play (play.google.com/store/account/orderhistory).</p>
<p><b>How do I report or block someone?</b> Tap the flag or ••• on their live, profile, reel, post or chat message.</p>
<p><b>How do I delete my account?</b> Profile &gt; Privacy &amp; safety &gt; Delete account, or <a href="delete-account.html">on the web</a>.</p>''')

page('delete-account.html','Delete your Umigo account',f'''<p>You can delete your account in the app: <b>Profile &gt; Privacy &amp; safety &gt; Delete account</b>. If you no longer have the app, ask here and we will delete it within 30 days and confirm by email or SMS.</p>
<div class="card"><b>What we delete:</b> your profile, photo, username, posts, reels, follows, chats, coins and diamonds balance, and settings.<br>
<b>What we keep:</b> payment records required by tax law (up to 8 years) and safety reports and bans (up to 1 year), without your profile.</div>
<form id="f"><label for="username">Username on Umigo</label><input id="username" name="username" placeholder="@yourname" autocomplete="username">
<label for="contact">Phone number or email on the account</label><input id="contact" name="contact" required>
<label for="note">Anything else (optional)</label><textarea id="note" name="note" rows="3"></textarea>
<button type="submit">Request deletion</button><p id="msg" class="muted"></p></form>
<p class="muted">Or email <a href="mailto:{EMAIL}?subject=Delete%20my%20Umigo%20account">{EMAIL}</a> from the address on your account.</p>''',
'''<script>
const API='https://umigo-token.onrender.com';
document.getElementById('f').addEventListener('submit',async e=>{e.preventDefault();const m=document.getElementById('msg');m.textContent='Sending…';
const body={username:username.value,contact:contact.value,note:note.value};
try{const r=await fetch(API+'/account/delete-request',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify(body)});
m.textContent=r.ok?'Got it. We will delete the account within 30 days and confirm with you.':'Could not send. Please email us instead.';}catch(_){m.textContent='Could not send. Please email us instead.';}});
</script>''')
print('pages ok')
