#!/usr/bin/env zsh

pulled_data=$(curl -s "https://lemmy.dbzer0.com/api/v3/post/list?sort=Hot&limit=20")
look_for="name"
# hunt for any "title" in the posts array
titles=("${(@f)$(jq -r '.posts[].post.name // empty' <<< "$pulled_data")}")

for title in "${titles[@]}"; do
	printf "$title \n"
done
