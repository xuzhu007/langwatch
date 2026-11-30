-- A pre-3.31 available media record with its original trace owner. The upgrade links this metadata.
INSERT INTO mydb."StoredObject"
    ("tenantId", id, status, purpose, "ownerKind", "ownerId", filename, sha256, "sizeBytes",
     "mediaType", "mediaTypeVerified", audiences, source, "createdAt", "availableAt")
VALUES
    ('rh_' || :'run' || '_p_team', 'rh_' || :'run' || '_media', 'available', 'trace_content',
     'trace', 'rh_' || :'run' || '_trace', 'trace-media.png', repeat('0', 64), 12,
     'image/png', true, '["traces:view"]'::jsonb, 'canonical', now(), now());
