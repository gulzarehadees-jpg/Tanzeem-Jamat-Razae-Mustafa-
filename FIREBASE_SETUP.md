# Firebase setup (Hinglish guide)

Ye app login (OTP), data (channels, posts, comments, likes) aur photo/video storage ke liye Firebase use karta hai.
Ye steps ek baar karne hain. Code me koi Firebase key likhne ki zaroorat nahi hai.

Package name (ye bilkul aisa hi rakhein): `com.tanzeem.razaemustafa`

---

## 1. Firebase project banayein

1. Browser me `https://console.firebase.google.com` kholein aur Google account se login karein.
2. "Create a project" (ya "Add project") dabayein.
3. Project ka naam likhein, jaise `Tanzeem Razae Mustafa`.
4. Google Analytics ki zaroorat nahi hai, use band kar sakte hain. "Create project" dabayein.

## 2. Android app add karein

1. Project ke home page par Android icon dabayein ("Add app" > Android).
2. Android package name me likhein: `com.tanzeem.razaemustafa`
3. App nickname optional hai. "Register app" dabayein.
4. Ab `google-services.json` file download karein ("Download google-services.json" button).
   Ye file safe rakhein. Ise kisi ko share na karein.
5. Baaki steps (SDK add karna) skip kar dein, wo is project me pehle se hain. "Next" aur "Continue to console" dabate jayein.

## 3. SHA-1 aur SHA-256 fingerprint add karein (OTP aur login ke liye zaroori)

1. GitHub par repo ke **Actions** tab me jayein. Latest run kholein.
2. Summary page par "Debug signing fingerprints" section me SHA-1 aur SHA-256 dikhenge.
3. Firebase console me Project settings (gear icon) > Your apps > Android app > "Add fingerprint" me dono values paste karein.
4. Note: ye fingerprint naye runner par badal sakta hai. Agar OTP "app verify nahi hua" jaisa error de, to naya run kholkar naya fingerprint add karein.

## 4. Phone (OTP) login chalu karein

1. Firebase console me left menu se **Build > Authentication** kholein.
2. "Get started" dabayein.
3. **Sign-in method** tab me "Phone" ko Enable karein aur save karein.
4. Testing ke liye "Phone numbers for testing" me apna number aur ek test OTP daal sakte hain (bina SMS ke test karne ke liye).
5. Note: real SMS OTP ke liye Firebase ka **Blaze** (pay-as-you-go) plan lag sakta hai. Free ka limit kam hai. Upgrade karne se pehle Firebase ki pricing page dekh lein.

## 5. Firestore database banayein

1. Left menu se **Build > Firestore Database** kholein. "Create database" dabayein.
2. Location me koi nearby region chunein (jaise `asia-south1` Mumbai). "Next" aur "Create".
3. Shuru me "Start in production mode" chalega. Ye theek hai, kyunki hum niche rules paste karenge.
4. **Rules** tab kholein. Repo me `firestore.rules` file ka poora text copy karke wahan paste karein aur **Publish** dabayein.

## 6. Storage banayein (photo aur video ke liye)

1. Left menu se **Build > Storage** kholein. "Get started" dabayein.
2. Location wahi chunein jo Firestore me thi. "Done".
3. **Rules** tab me repo ki `storage.rules` file ka text copy karke paste karein aur **Publish** dabayein.

## 7. google-services.json GitHub par upload karein

1. GitHub par repo kholein: `gulzarehadees-jpg/Tanzeem-Jamat-Razae-Mustafa-`.
2. Folder me jayein `android` > `app`. (Path ye hona chahiye: `android/app/`)
3. "Add file" > "Upload files" dabayein.
4. Downloaded `google-services.json` file ko yahan drag karein. Naam bilkul `google-services.json` hi ho.
5. Neeche "Commit changes" dabayein.
6. Ye commit hote hi GitHub Actions dobara chalega.

## 8. APK download karein

1. **Actions** tab me latest run kholein.
2. Agar run green (sahi) ho, to neeche **Artifacts** section me `tanzeem-debug-apk` mil jayega. Use download karein.
3. Zip file ke andar `app-debug.apk` hogi. Phone par install karne ke liye ise khol kar install karein. Phone me "unknown apps se install" ki permission dena pad sakta hai.

Agar run red hai aur message me "google-services.json missing" likha hai, to Step 7 dobara karein.

## 9. Main Admin number set karein (IMPORTANT)

Pehla Main Admin wo number hoga jo app me sabse pehle sab kuch manage karega.
Ye number do jagah rakhna hai aur dono ek jaise hone chahiye:

1. `lib/config.dart` me `mainAdminPhones` list me apna number likhein, jaise `'+919876543210'` (country code ke saath).
2. `firestore.rules` me `isMainPhone()` wali line me bhi wahi number likhein (abhi placeholder `+910000000000` hai).
   Phir Firestore Rules ko dobara **Publish** karein.

Ye number change karne ke baad app dobara build karein (GitHub par commit karne se build chal jayega).

## 10. Notes

- Notifications: abhi app me jab naya post aata hai to andar hi banner dikhta hai. Phone band hone par push notification bhejne ke liye alag server function ki zaroorat hogi. Ye agla step hai.
- Pehli baar build hone par code me kuch chhoti galtiyan nikal sakti hain. Agar build red ho, to error ka text bhej dein.
- Ye app abhi kisi real phone par test nahi hui hai. Pehle 2-3 logon se test karwayein.
- Urdu text ke liye phone me Urdu font default se available hona chahiye (zyadatar Android phones me hota hai).
