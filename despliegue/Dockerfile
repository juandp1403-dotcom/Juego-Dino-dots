FROM nginx:1-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY web /usr/share/nginx/html
RUN gzip -k /usr/share/nginx/html/*.wasm /usr/share/nginx/html/*.pck /usr/share/nginx/html/*.js
