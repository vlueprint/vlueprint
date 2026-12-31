----------------------------
-- expose only /sparql, allow CORS
-- /DAV や /conductor などの既定の仮想パスは、削除してもサーバーの起動時に
-- 作り直される。そのため起動のたびに呼ばれる DBEV_STARTUP で、/sparql 以外を存在しない
-- ディレクトリに向けて 404 にする。
----------------------------
create procedure DB.DBA.DBEV_STARTUP ()
{
  declare paths any;
  paths := (select vector_agg (vector (HP_HOST, HP_LISTEN_HOST, HP_LPATH)) from DB.DBA.HTTP_PATH);
  foreach (any p in paths) do
    {
      DB.DBA.VHOST_REMOVE (vhost=>p[0], lhost=>p[1], lpath=>p[2]);
      if (p[2] <> '/sparql')
        DB.DBA.VHOST_DEFINE (vhost=>p[0], lhost=>p[1], lpath=>p[2], ppath=>'/disabled/', is_dav=>0);
    }
  DB.DBA.VHOST_DEFINE (
    lhost=>'*ini*',
    vhost=>'*ini*',
    lpath=>'/sparql',
    ppath=>'/!sparql/',
    is_dav=>1,
    is_brws=>0,
    vsp_user=>'dba',
    ses_vars=>0,
    opts=>vector ('browse_sheet', '', 'noinherit', 'yes', 'cors', '*', 'cors_restricted', 0),
    is_default_host=>0
  );
}
;
DB.DBA.DBEV_STARTUP ();

----------------------------
-- allow federated queries
----------------------------
grant select on "DB.DBA.SPARQL_SINV_2" to "SPARQL";
grant execute on "DB.DBA.SPARQL_SINV_IMP" to "SPARQL";
