# نشر DistriTour على عدة سيرفرات (متطلب 2.7)

## الفكرة
كل خدمة على سيرفر مختلف:

| سيرفر | الملف | شو بيشتغل عليه |
|---|---|---|
| 1 (infra) | `docker-compose.server1.yml` | PostgreSQL, RabbitMQ, Consul, Traefik |
| 2 | `docker-compose.server2.yml` | auth_service |
| 3 | `docker-compose.server3.yml` | client_service + worker + expirer |
| 4 | `docker-compose.server4.yml` | livreur_service |

الخدمات بتسجّل حالها بـ Consul على السيرفر 1 بعنوان IP تاعها (`SERVICE_ADDRESS`)، و Traefik بياخد المسارات من Consul ويوجّه الطلبات للسيرفرات. تطبيق Flutter بيحكي بس مع `http://<IP سيرفر 1>:8088`.

## ايش بدك
4 سيرفرات تشوف بعض على الشبكة: 4 VPS، أو 4 VMs (VirtualBox/VMware بوضع Bridged)، أو 4 أجهزة على نفس الشبكة. على كل واحد: Ubuntu + Docker (`curl -fsSL https://get.docker.com | sh`).
حاجة صغيرة: ممكن تشتغل بـ 3 سيرفرات بس بتدمج auth مع livreur، لكن الأفضل 4 عشان الشرط "كل microservice على سيرفر".

## الخطوات
**0. جهّز الملفات على كل سيرفر:** انسخ مجلد `services` كامل (Git clone أو scp أو zip) وادخل عليه.

**1. اعمل `.env` على كل سيرفر:** `cp .env.example .env` وعدّل:
```
INFRA_IP=<IP سيرفر 1>          # نفس القيمة على الكل
MY_IP=<IP هاد السيرفر نفسه>    # مختلفة لكل سيرفر
DB_PASSWORD=<باسوورد قوي>      # نفس القيمة على الكل
```

**2. افتح البورتات (firewall):**
- سيرفر 1: 8088 (للتطبيق)، و 5432 / 5672 / 8500 من سيرفرات 2-4 بس.
- سيرفر 2: 8000 · سيرفر 3: 8001 · سيرفر 4: 8002 (من سيرفر 1، وسيرفر 3 لازم يتفتح كمان من سيرفر 4 لأن livreur بيسأل client).

**3. شغّل بهالترتيب (مهم):**
```
# سيرفر 1 أولاً
docker compose -f docker-compose.server1.yml --env-file .env up -d
# بعد ما يشتغل، على كل سيرفر من 2 لـ 4 (واحد واحد)
docker compose -f docker-compose.server2.yml --env-file .env up -d --build    # سيرفر 2
docker compose -f docker-compose.server3.yml --env-file .env up -d --build    # سيرفر 3
docker compose -f docker-compose.server4.yml --env-file .env up -d --build    # سيرفر 4
```
الخدمة الأولى بتعمل الـ migrations على الـ DB البعيدة تلقائياً.

**4. تحقق (هاد الي بدك تصوّره للدكتور):**
```
./verify.sh <IP سيرفر 1>
```
لازم يطلع: كل خدمة بعنوان IP مختلف و `passing`، و Traefik بيرد (400/401 مش 404).
كمان صوّر:
- `docker ps` على كل سيرفر (كل واحد فيه خدمته بس)؛
- واجهة Consul: `http://<IP سيرفر 1>:8500` (صفحة Services، العناوين مختلفة)؛
- لوحة Traefik: `http://<IP سيرفر 1>:8080` (Routers/Services)؛
- RabbitMQ: `http://<IP سيرفر 1>:15672` (guest/guest، الطابور `notifications`)؛
- `hostname` أو `ip a` على كل سيرفر بجانب الـ `docker ps`.

**5. اختبار الـ async (بند 5 بالدليل):** من التطبيق (أو curl) خلي client ينشئ طلب وlivreur يقبله، بعدين `GET /api/notifications/` وبتلاقي الإشعار. (الرسالة مرت من RabbitMQ على سيرفر 1 للـ worker على سيرفر 3.)

**6. اختبار Load balancing (بيقوّي نقطة Traefik):** على سيرفر إضافي (أو سيرفر 2) شغّل نسخة ثانية من client:
```
docker compose -f docker-compose.server3.yml --env-file .env up -d --build client
```
بتظهر بـ Consul نسختين من `client` وTraefik بيوزّع عليهم (الـ MY_IP لازم يكون IP السيرفر الجديد).

**7. ربط تطبيق Flutter:** غيّر الـ base URL بـ `api.dart` لـ `http://<IP سيرفر 1>:8088`.

## تحديث الكتالوغ والحجز (الميزة الجديدة)

الميزة الجديدة (الموزّع ينشر منتج ← التاجر يشوفه ويطلب كمية ← القبول يحجز الكمية من الستوك) بدها:

**1. إعادة بناء الخدمات الثلاثة** (الـ Dockerfile بينفّذ `migrate` لحاله عند الإقلاع):
```
# سيرفر 2 (auth): endpoint جديد /api/auth/livreurs/
docker compose -f docker-compose.server2.yml --env-file .env up -d --build
# سيرفر 3 (client): migration 0003 (distributeur_id, produit_id)
docker compose -f docker-compose.server3.yml --env-file .env up -d --build
# سيرفر 4 (livreur): migration 0002 (unite) + /api/catalogue/ + الحجز
docker compose -f docker-compose.server4.yml --env-file .env up -d --build
```

**2. مسار Traefik الجديد:** `register.py` صار يسجّل `PathPrefix(/api/catalogue)` مع
خدمة `livreur`. يعني لازم سيرفر 4 يعيد التسجيل بـ Consul (الإقلاع بيعملها لحاله)،
وبعدها `GET http://<IP سيرفر 1>:8088/api/catalogue/` بيرد 401 مش 404.

**3. `SERVICE_TOKEN`:** `client_service` بيحكي مع `/api/stock/reserver/` و
`/api/stock/liberer/` بهاد المفتاح المشترك (لأن التاجر لما يلغي طلبه لازم ترجع
الكمية لستوك الموزّع). القيمة الافتراضية نفسها بالخدمتين فبتشتغل بدون إعداد، بس
الأفضل تحطها بـ `.env` على سيرفر 3 و 4 **بنفس القيمة**:
```
SERVICE_TOKEN=<مفتاح قوي نفسه على السيرفرين>
```

**4. تحقّق سريع بعد الإقلاع:**
```
./verify.sh <IP سيرفر 1>
python test_api.py gateway        # من جهازك، بعد ما تبدّل عناوين A/C/L لـ <IP سيرفر 1>:8088
```

## قبل العرض النهائي
- بدّل `--api.insecure=true` (لوحة Traefik) وسكّر 8080 و 15672.
- غيّر باسوورد RabbitMQ (guest) ومفتاح JWT المشترك.
- الأفضل HTTPS: حط Caddy أو شهادة على Traefik بسيرفر 1.
