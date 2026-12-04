FROM node:24-alpine
WORKDIR /juego
COPY package.json package-lock.json ./
RUN npm ci --omit=dev
COPY servidor.mjs ./
COPY web web
RUN gzip -k web/*.wasm web/*.pck web/*.js
CMD ["node", "servidor.mjs"]
