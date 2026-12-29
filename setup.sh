#!/bin/bash
PROJ=mmg-alex-west
echo "=== STEP0 start ==="
TOKEN=$(gcloud auth print-access-token 2>/dev/null)
if [ -z "$TOKEN" ]; then echo "NO TOKEN"; exit 1; fi
echo "=== STEP1 token ok ==="

echo "=== STEP2 addFirebase ==="
curl -s -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{}' "https://firebase.googleapis.com/v1beta1/projects/$PROJ:addFirebase" -w "\nHTTP:%{http_code}\n" | head -c 600
echo
for i in 1 2 3 4 5 6 7 8 9 10; do
  sleep 10
  AVAIL=$(curl -s -H "Authorization: Bearer $TOKEN" "https://firebase.googleapis.com/v1beta1/projects/$PROJ" | head -c 300)
  echo "poll$i: $AVAIL" | head -c 300
  echo
  case "$AVAIL" in
    *projectId*) break ;;
  esac
done

echo "=== STEP3 webApp ==="
APP=$(curl -s -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"displayName":"MMG Alex West"}' "https://firebase.googleapis.com/v1beta1/projects/$PROJ/webApps")
echo "APP=$APP" | head -c 500
echo
sleep 8
LIST=$(curl -s -H "Authorization: Bearer $TOKEN" "https://firebase.googleapis.com/v1beta1/projects/$PROJ/webApps")
echo "LIST=$LIST" | head -c 600
echo
APPID=$(echo "$LIST" | tr ',' '\n' | grep -m1 'appId' | sed 's/.*"appId": *"//;s/".*//')
echo "APPID=$APPID"
if [ -n "$APPID" ]; then
  echo "=== STEP4 config ==="
  CFG=$(curl -s -H "Authorization: Bearer $TOKEN" "https://firebase.googleapis.com/v1beta1/projects/$PROJ/webApps/$APPID/config")
  echo "CONFIG=$CFG"
fi

echo "=== STEP5 firestore ==="
curl -s -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"locationId":"nam5","type":"FIRESTORE_NATIVE"}' \
  "https://firestore.googleapis.com/v1/projects/$PROJ/databases?databaseId=default" -w "\nFSHTTP:%{http_code}\n" | head -c 500
echo

echo "=== STEP6 email/password provider ==="
curl -s -X PATCH -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"signIn":{"email":{"enabled":true,"passwordRequired":true},"anonymous":{"enabled":false}}}' \
  "https://identitytoolkit.googleapis.com/admin/v2/projects/$PROJ/config?updateMask=signIn" -w "\nIDPHTTP:%{http_code}\n" | head -c 500
echo

echo "=== STEP7 done ==="
