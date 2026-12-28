-- The legacy record survives, keeps exactly one matching owner, and keeps its retention anchor.
SELECT count(*) = 1 AND bool_and(link."createdAt" = obj."createdAt"
       AND (link."retainUntil" IS NULL OR link."retainUntil" > obj."createdAt"))
FROM mydb."StoredObject" obj
JOIN mydb."StoredObjectOwner" link
  ON (link."tenantId", link."objectId", link."ownerKind", link."ownerId") =
     (obj."tenantId", obj.id, obj."ownerKind", obj."ownerId")
WHERE obj."tenantId" = 'rh_' || :'run' || '_p_team'
  AND obj.id = 'rh_' || :'run' || '_media' AND obj.status = 'available'
  AND obj."ownerKind" = 'trace' AND obj."ownerId" = 'rh_' || :'run' || '_trace';

-- Both rows must still exist, with all three token values cleared.
SELECT EXISTS (
    SELECT 1 FROM mydb."Account" WHERE id = 'rh_' || :'run' || '_acct'
      AND access_token IS NULL AND refresh_token IS NULL AND id_token IS NULL
) AND EXISTS (
    SELECT 1 FROM mydb."AccountCredential" WHERE id = 'rh_' || :'run' || '_credential'
      AND "accessToken" IS NULL AND "refreshToken" IS NULL AND "idToken" IS NULL
);

-- Include the archived project, which receives no traffic to lazily fill the digest.
SELECT count(*) = 4 AND bool_and("apiKeyHash" IS NOT DISTINCT FROM encode(sha256(convert_to("apiKey", 'UTF8')), 'hex'))
FROM mydb."Project"
WHERE id IN ('rh_' || :'run' || '_p_team', 'rh_' || :'run' || '_p_personal',
             'rh_' || :'run' || '_p_archived', 'rh_' || :'run' || '_p_org_b');
