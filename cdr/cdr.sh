#!/bin/bash

login="Action: login
Username: manager
Secret: manager
Events: cdr
"

waitForEnd=1

function renew_hms_token () {
    # Get HMS Token
    response=$(curl -s -H 'Content-Type: application/json' \
		    -X POST \
		    -d "{\"grant_type\": \"client_credentials\", \"client_id\": ${HMS_CLIENT_ID}, \"client_secret\": \"${HMS_CLIENT_SECRET}\"}" \
		    "${HMS_ENDPOINT}/oauth/token")

    echo "$response" | jq -r '.access_token' > /tmp/hms-token

    echo "New HMS Token Requested" >&2
}

function submit_cdr () {
    json="$1"

    token=$(cat /tmp/hms-token)
    
    status_code=$(curl -s -H 'Content-Type: application/json' \
		       -H "Authorization: Bearer $token" \
		       -X POST \
		       -d "$json" \
		       -o /dev/null --write-out "%{http_code}" \
		       "${HMS_ENDPOINT}/api/cc/phones/reporting/cdr")

    echo "$status_code"
}

if [ ! -f /tmp/hms-token ] ; then
    renew_hms_token
fi

echo "$login" | nc 172.17.0.1 5038 | while read line ; do
    line=$(echo "$line" | sed 's/\r$//')

    if [ "$waitForEnd" == "1" ] ; then
	if [ "$line" == "" ] ; then
	    waitForEnd=0
	fi
	continue
    fi

    key=$(echo "$line" | sed 's/: .*//g')
    value=$(echo "$line" | sed 's/.*: //g;s/"/\\\\"/g')

    if [ "$line" == "" ] ; then
	echo -e "}"
	continue
    elif [ "$line" == "Event: Cdr" ] ; then
	echo -n "{"
    else
	echo -n ", "
    fi
    
    echo -n "\"$key\": \"$value\""

done | while read json ; do
    echo "CDR Post" >&2
    status=$(submit_cdr "$json")
    
    if [ "$status" == "302" ] || [ "$status" == "401" ]; then
	renew_hms_token
	echo "... Retrying CDR POST" >&2
	status=$(submit_cdr "$json")
    fi
done
