# «Рецепт» контейнера: беремо готовий вебсервер nginx і кладемо в нього наш сайт.
FROM nginx:1.27-alpine

COPY nginx/default.conf /etc/nginx/conf.d/default.conf
COPY site/ /usr/share/nginx/html/
COPY incident-sim/ /usr/share/nginx/html/incidents/

EXPOSE 80
