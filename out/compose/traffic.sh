#!/bin/sh
# Shopping flow of src/load-generator/scenario.yml, with curl. Usage: traffic.sh [iterations, default: 10]
# B is the base URL of the ui service. From inside the Compose network:
#   docker run --rm --network retail-sample_default -e B=http://ui:8080 -v "$PWD/out/compose/traffic.sh:/traffic.sh:ro" curlimages/curl:8.11.1 sh /traffic.sh 10
B=${B:-http://localhost:8888}
IDS="cc789f85-1476-452a-8100-9e74502198e0
87e89b11-d319-446d-b9be-50adcca5224a
4f18544b-70a5-4352-8e19-0d070f46745d
79bce3f3-935f-4912-8c62-0d2f3e059405
d27cf49f-b689-4a75-a249-d373e0330bb5
1ca35e86-4b4c-4124-b6b5-076ba4134d0d
631a3db5-ac07-492c-a994-8cd56923c112
8757729a-c518-4356-8694-9e795a9b3237
d4edfedb-dbe9-4dd9-aae8-009489394955"
for i in $(seq 1 ${1:-10}); do
  J=/tmp/rs-cookies-$i; rm -f $J
  c() { curl -s -o /dev/null -w "%{http_code} " -b $J -c $J "$@"; }
  c $B/home; c $B/catalog
  for id in $IDS; do c $B/catalog/$id; done
  P=$(echo $IDS | tr ' ' '\n' | awk -v r=$RANDOM 'BEGIN{srand(r)} {a[NR]=$0} END{print a[int(rand()*NR)+1]}')
  c -X POST -d productId=$P $B/cart; c $B/cart; c $B/checkout
  c -X POST -d firstName=John -d lastName=Doe -d email=john_doe@example.com -d "streetAddress=100 Main Street" -d city=Anytown -d state=CA -d zipCode=11111 $B/checkout
  c -X POST -d token=priority-mail $B/checkout/delivery
  c -X POST -d "cardHolder=John Doe" -d cardNumber=1234567890123456 -d expiryDate=01/35 -d cvc=123 $B/checkout/payment
  echo
done
