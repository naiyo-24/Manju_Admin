FROM ghcr.io/cirruslabs/flutter:stable AS build

WORKDIR /app
RUN git -C /sdks/flutter fetch --depth 1 origin 3.50.1 && git -C /sdks/flutter checkout -B stable FETCH_HEAD && flutter --version
COPY pubspec.* ./
RUN flutter pub get

COPY . .
RUN flutter build web --release --no-tree-shake-icons --pwa-strategy=none

FROM nginx:stable-alpine
COPY nginx/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html

EXPOSE 5196
CMD ["nginx", "-g", "daemon off;"]
