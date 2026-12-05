#!/usr/bin/env zsh

# colours
export GUM_CHOOSE_CURSOR_FOREGROUND=9
export GUM_CHOOSE_ITEM_FOREGROUND=7
export GUM_CHOOSE_HEADER_FOREGROUND=1
export FOREGROUND=7
export BORDER=rounded
export BORDER_FOREGROUND=1
export GUM_SPIN_SPINNER="line"
export PADDING="0 0"

# check if the required tools are present:
viu_output=$(viu --version)
gum_output=$(gum --version)
glow_output=$(glow --version)

# install if not
if [[ glow_output == "zsh: command not found: glow" ]]; then
	go install charm.land/glow/v3@latest
fi
if [[ gum_output == "zsh: command not found: gum" ]]; then
	go install charm.land/gum/v2@latest
fi
if [[ viu_output == "zsh: command not found: viu" ]]; then
	cargo install viu
fi

# init vars
pulled_data=""
titles=()
bodies=()
chosen_post=""
chosen_post_index=""
key_pressed=""
app_data="$HOME/.tui-lemmy"
max_posts_pulled=20
sort_by="Hot"
username=""
userfile="${app_data}/username.dat"
password=""
passfile="${app_data}/password.dat"
is_signed_in=0
lemmy_instance_file="${app_data}/instance.dat"

mkdir -p "$app_data"

if [[ ! -f $lemmy_instance_file ]]; then
	lemmy_instance=$(gum input --placeholder "instance URL (you wont need to do this again)")
	echo "$lemmy_instance" > "$lemmy_instance_file"
fi
lemmy_instance=$(/usr/bin/cat $lemmy_instance_file)

if [[ ! -f $userfile || ! -f $passfile ]]; then
	is_signed_in=0
else
	is_signed_in=1
	username=$(/usr/bin/cat $userfile)
	password=$(/usr/bin/cat $passfile)
fi

# a landing page
function home_page() {
	if [[ $is_signed_in == 0 ]]; then
		gum style "sign in to your lemmy account (optional)"
		username=$(gum input --placeholder "username")
		password=$(gum input --placeholder "password")
		echo "$username" > "${app_data}/username.dat"
		echo "$password" > "${app_data}/password.dat"
		is_signed_in=1
	else
		gum style "logged in as $username"
	fi
}

# browse posts on your instance
function post_browser() {
	clear
	# render title
	figlet -f slant "TUI lemmy"
	gum style "browsing ${lemmy_instance} as @${username}"

	# get posts
	gum spin --title "curling posts..." --show-output -- curl -s "https://${lemmy_instance}/api/v3/post/list?sort=${sort_by}&limit=${max_posts_pulled}" > /tmp/lemmy-posts-data.json
	pulled_data=$(/usr/bin/cat /tmp/lemmy-posts-data.json)

	# find important info
	titles=("${(@f)$(jq -r '.posts[].post.name' <<< "$pulled_data")}")
	bodies=("${(@0)$(jq -r '.posts[].post.body | . + "\u0000"' <<< "$pulled_data")}")
	img_links=("${(@f)$(jq -r '.posts[].image_details.link' <<< "$pulled_data")}")
	comm_names=("${(@f)$(jq -r '.posts[].community.name' <<< "$pulled_data")}")

	# let the user pick a post
	chosen_post=$(gum choose --header "Select a post (top ${max_posts_pulled}, sorted by ${sort_by})" "${titles[@]}") || exit
	chosen_post_index=${titles[(Ie)${chosen_post}]}
}

# read a selected post
function read_post() {
	clear
	# print community name & user info
	gum style --border none --foreground "1" "c/${comm_names[$chosen_post_index]}"

	# print title
	gum style "${chosen_post}"

	# cache images
	img_path=$(mktemp /tmp/img_XXXXXXXXX.webp)
	curl -s "${img_links[$chosen_post_index]}" -o "$img_path"
	viu "$img_path" --width 80 2>/dev/null

	# print body
	echo "${bodies[$chosen_post_index]}" | glow -w 80
}

# main view loop
home_page
post_browser
read_post
while true; do
	read -k1 -s key_pressed
	if [[ $key_pressed == $'\e' ]]; then
		post_browser
		read_post
	fi
	if [[ $key_pressed == "d" ]]; then
		gum confirm "delete instance records?" && rm "$lemmy_instance_file"
	fi
done
