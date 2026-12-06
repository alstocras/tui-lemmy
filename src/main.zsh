#!/usr/bin/env zsh

# colours
export GUM_CHOOSE_CURSOR_FOREGROUND=9
export GUM_CHOOSE_ITEM_FOREGROUND=7
export GUM_CHOOSE_HEADER_FOREGROUND=1
export GUM_INPUT_CURSOR_FOREGROUND=1
export GUM_INPUT_PROMPT_FOREGROUND=1
export GUM_INPUT_HEADER_FOREGROUND=1
export FOREGROUND=7
export GUM_CHOOSE_HEADER="perform an action:"
export BORDER=rounded
export BORDER_FOREGROUND=1
export GUM_SPIN_SPINNER="line"
export PADDING="0 0"

# check if the required tools are present:
viu_output=$(viu --version)
gum_output=$(gum --version)
glow_output=$(glow --version)

# install if not
if (( ! $+commands[glow] )); then
	go install charm.land/glow/v3@latest
fi
if (( ! $+commands[gum] )); then
	go install charm.land/gum/v2@latest
fi
if (( ! $+commands[viu] )); then
	cargo install viu
fi

# init vars
page="home"
prev_page="home"
pulled_data=""
titles=()
bodies=()
chosen_post=""
chosen_post_index=""
key_pressed=""
app_data="$HOME/.local/state/tui-lemmy"
max_posts_pulled=20
sort_by="Hot"
is_signed_in=0
lemmy_instance_file="${app_data}/instance"
jwt_file="${app_data}/jwt"
jwt=""
username=""

mkdir -p "$app_data"

if [[ ! -f $lemmy_instance_file ]]; then
	lemmy_instance=$(gum input --placeholder "instance URL (you wont need to do this again)")
	echo "$lemmy_instance" > "$lemmy_instance_file"
fi
lemmy_instance=$(/usr/bin/cat $lemmy_instance_file)

if [[ ! -f $jwt_file ]]; then
	is_signed_in=0
else
	is_signed_in=1
fi

# a landing page
function home_page() {
	clear
	# render header
	figlet -f slant "TUI lemmy"

	if [[ $is_signed_in == 0 ]]; then
		gum style "sign in to your lemmy account (you only need to do this once)"
		lemmy_instance=$(gum input --placeholder "instance")
		username=$(gum input --placeholder "username")
		password=$(gum input --password --placeholder "password")
		gum spin --title "querying ${lemmy_instance}..." -- curl -s -X POST -H "Content-Type: application/json" -d '{"username_or_email":"'"${username}"'", "password":"'"${password}"'"}' "https://${lemmy_instance}/api/v3/user/login" | jq -r '.jwt' > $jwt_file
		is_signed_in=1
	else
		jwt=$(/usr/bin/cat $jwt_file)
		gum spin --title "curling profile data..." -- curl -s "https://${lemmy_instance}/api/v3/site" -H "Authorization: Bearer $jwt" | jq -r '.my_user.local_user_view.person.name' > "${app_data}/username"
		gum style "logged in as $(/usr/bin/cat ${app_data}/username)"

		action=$(gum choose "[ browse posts ]" "[ quit ]")
		if [[ $action == "[ browse posts ]" ]]; then
			page="browse"
		elif [[ $action == "[ quit ]" ]]; then
			exit
		fi
	fi
}

# browse posts on your instance
function post_browser() {
	clear
	# render header
	figlet -f slant "TUI lemmy"
	gum style "browsing ${lemmy_instance}"

	# get posts
	gum spin --title "curling posts..." --show-output -- curl -s "https://${lemmy_instance}/api/v3/post/list?sort=${sort_by}&limit=${max_posts_pulled}" > /tmp/lemmy-posts-data.json
	pulled_data=$(/usr/bin/cat /tmp/lemmy-posts-data.json)

	# find important info
	titles=("${(@f)$(jq -r '.posts[].post.name' <<< "$pulled_data")}")
	post_ids=("${(@f)$(jq -r '.posts[].post.id' <<< "$pulled_data")}")
	bodies=("${(@0)$(jq -r '.posts[].post.body | . + "\u0000"' <<< "$pulled_data")}")
	img_links=("${(@f)$(jq -r '.posts[].image_details.link' <<< "$pulled_data")}")
	comm_names=("${(@f)$(jq -r '.posts[].community.name' <<< "$pulled_data")}")

	# let the user pick a post
	chosen_post=$(gum choose --header "Select a post (top ${max_posts_pulled}, sorted by ${sort_by})" "[ refresh ]" "[ go home ]" "${titles[@]}") || exit
	if [[ $chosen_post == "[ go home ]" ]]; then
		page="home"
	elif [[ $chosen_post == "[ refresh ]" ]]; then
		page="browse"
	else
		chosen_post_index=${titles[(Ie)${chosen_post}]}
		page="read"
	fi
}

# read a selected post
function read_post() {
	clear
	# render header
	figlet -f slant "TUI lemmy"

	# save id
	post_id=${post_ids[${chosen_post_index}]}
	echo $post_id

	# print community name & user info
	gum style --border none --foreground "1" "c/${comm_names[$chosen_post_index]}"

	# print title
	gum style "${chosen_post}"

	# cache images
	img_path=$(mktemp /tmp/img_XXXXXXXXX.webp)
	curl -s "${img_links[$chosen_post_index]}" -o "$img_path"
	viu "$img_path" --width 80 2>/dev/null

	# print body
	(echo "${bodies[$chosen_post_index]}" | glow -w 80 -s auto) | less -R

	action=$(gum choose "[ reread post ]" "[ back ]" "[ home ]" "[ view comments ]")
	if [[ $action == "[ back ]" ]]; then
		page="browse"
	elif [[ $action == "[ home ]" ]]; then
		page="home"
	elif [[ $action == "[ reread post ]" ]]; then
		page="read"
	elif [[ $action == "[ view comments ]" ]]; then
		comment_details=$(curl -s "https://${lemmy_instance}/api/v3/comment/list?post_id=${post_id}&sort=Hot&limit=50")
		comment_levels=()
		comment_bodies=("${(@0)$(jq -r '.comments[].comment.content + "\u0000"' <<< "$comment_details")}")
		comment_paths=("${(@f)$(jq -r '.comments[].comment.path' <<< "$comment_details")}")
		for i in {1..$#comment_bodies}; do
			comment_levels[$i]=$(( ${#comment_paths[$i]//[^.]} - 2 ))
		done
		gum choose "$comment_levels[@]"
	fi

}

home_page
# main view loop
while true; do
	if [[ $page == "browse" ]]; then
		post_browser
	elif [[ $page == "read" ]]; then
		read_post
	else
		home_page
	fi
done
