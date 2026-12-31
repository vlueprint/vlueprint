# 7.2.17 以降は、匿名の SPARQL から使える組み込み関数が既定で制限されている。バージョンを下げないこと
FROM openlink/virtuoso-opensource-7:7.2.17@sha256:0dbe1ab4fa0cb7bbafc1f6c0c2b0a5d6f22d918dbd17672f2ddb24580aa6756a

COPY ./scripts /scripts
# ベースイメージの VOLUME (/database) に置いたデータはイメージに残らないため /data を使う
RUN install -d -o virtuoso -g virtuoso /data
COPY --chown=virtuoso:virtuoso ./toLoad /data/toLoad

USER virtuoso
WORKDIR /data

RUN bash /scripts/setup.sh

ENV PORT 8080

ENTRYPOINT []
CMD ["bash", "/scripts/start.sh"]
