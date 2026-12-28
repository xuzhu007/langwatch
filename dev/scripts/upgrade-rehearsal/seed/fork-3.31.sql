-- A 3.31 media record and the owner the previous release already linked.
BEGIN;
INSERT INTO mydb."StoredObject"
    ("tenantId", id, status, purpose, "ownerKind", "ownerId", filename, sha256, "sizeBytes",
     "mediaType", "mediaTypeVerified", audiences, source, "createdAt", "availableAt")
VALUES
    ('rh_' || :'run' || '_p_team', 'rh_' || :'run' || '_media', 'available', 'trace_content',
     'trace', 'rh_' || :'run' || '_trace', 'trace-media.png', repeat('0', 64), 12,
     'image/png', true, '["traces:view"]'::jsonb, 'canonical', now(), now());

INSERT INTO mydb."StoredObjectOwner" ("tenantId", "objectId", "ownerKind", "ownerId", "createdAt")
SELECT "tenantId", id, "ownerKind", "ownerId", "createdAt"
FROM mydb."StoredObject" WHERE "tenantId" = 'rh_' || :'run' || '_p_team'
  AND id = 'rh_' || :'run' || '_media';

-- The upgrade must clear the saved OAuth tokens in both generations of the identity store.
INSERT INTO mydb."Account" (id, "userId", provider, "providerAccountId", access_token, refresh_token, id_token)
VALUES ('rh_' || :'run' || '_acct', 'rh_' || :'run' || '_u_never', 'github',
        'rh_' || :'run' || '_gh', 'fixture-access', 'fixture-refresh', 'fixture-id');
INSERT INTO mydb."AccountCredential" (id, "userId", provider, "accessToken", "refreshToken", "idToken")
VALUES ('rh_' || :'run' || '_credential', 'rh_' || :'run' || '_u_never', 'github',
        'fixture-access', 'fixture-refresh', 'fixture-id');
COMMIT;
