# Dockerfile cho bản deploy riêng (Hugging Face Spaces hoặc Render).
# Port mặc định 7860 theo yêu cầu của Docker Spaces; PaaS khác tự cấp PORT.
FROM node:22-alpine

WORKDIR /app

COPY assets/flutter_quiz_300.json ./assets/flutter_quiz_300.json
COPY server ./server

ENV PORT=7860
EXPOSE 7860

USER node

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:'+(process.env.PORT||7860)+'/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

CMD ["node", "server/server.js"]
