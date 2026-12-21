#!/bin/sh
set -eu

rm -rf ./pbr
mkdir -p ./pbr
cd ./pbr

fetch_file() {
  out="$1"
  url="$2"
  if command -v wget >/dev/null 2>&1; then
    wget --no-check-certificate -q -O "$out" "$url"
  else
    curl -fsSLk -o "$out" "$url"
  fi
}

emit_route_rules() {
  table="$1"
  shift
  cat "$@" | tr -d '\r' | awk -v table="$table" '
    $1 ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(\/[0-9]+)?$/ && !seen[$1]++ {
      print "add dst-address=" $1 " action=lookup table=" table
    }
  '
}

emit_address_list() {
  list="$1"
  shift
  cat "$@" | tr -d '\r' | awk -v list="$list" '
    $1 ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(\/[0-9]+)?$/ && !seen[$1]++ {
      print "add list=" list " address=" $1
    }
  '
}

#电信
fetch_file ct.txt https://ispip.clang.cn/chinatelecom_cidr.txt
#联通
fetch_file cu.txt https://ispip.clang.cn/unicom_cnc_cidr.txt
#移动
fetch_file cm.txt https://ispip.clang.cn/cmcc_cidr.txt
#铁通
fetch_file crtc.txt https://ispip.clang.cn/crtc_cidr.txt
#教育网
fetch_file cernet.txt https://ispip.clang.cn/cernet_cidr.txt
#长城宽带/鹏博士
fetch_file gwbn.txt https://ispip.clang.cn/gwbn_cidr.txt
#其他
fetch_file other.txt https://ispip.clang.cn/othernet_cidr.txt

{
  echo "/ip route rule"
  emit_route_rules CT ct.txt cu.txt cernet.txt gwbn.txt other.txt
  emit_route_rules CMCC cm.txt crtc.txt
} > ../ros-pbr-CT-CMCC.rsc

{
  echo "/ip firewall address-list"
  emit_address_list dpbr-CT ct.txt cu.txt cernet.txt gwbn.txt other.txt
  emit_address_list dpbr-CMCC cm.txt crtc.txt
} > ../ros-dpbr-CT-CMCC.rsc

######电信联通
{
  echo "/ip firewall address-list"
  emit_address_list dpbr-CT ct.txt cm.txt crtc.txt cernet.txt gwbn.txt other.txt
  emit_address_list dpbr-CU cu.txt
} > ../ros-dpbr-CT-CU.rsc

######电信联通移动
{
  echo "/ip firewall address-list"
  emit_address_list dpbr-CT ct.txt crtc.txt cernet.txt gwbn.txt other.txt
  emit_address_list dpbr-CU cu.txt
  emit_address_list dpbr-CMCC cm.txt
} > ../ros-dpbr-CT-CU-CMCC.rsc

cd ..
rm -rf ./pbr
