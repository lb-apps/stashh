import express, { Router } from "express";
import { AppHttpError } from "../../errors/appHttpError.js";
import { sendError, sendSuccess } from "../../http/response.js";
import { createMeServiceFromRequest } from "./factory.js";
import { PROFILE_PHOTO_UPLOAD_LIMIT } from "./photo.js";

export const meRouter = Router();

meRouter.get("/", async (req, res, next) => {
  const userId = req.user?.sub;
  if (!userId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }

  try {
    sendSuccess(res, req, 200, await createMeServiceFromRequest(req).getMe(userId));
  } catch (error) {
    next(error);
  }
});

meRouter.put("/photo", express.raw({ type: "image/*", limit: PROFILE_PHOTO_UPLOAD_LIMIT }), async (req, res, next) => {
  const userId = req.user?.sub;
  if (!userId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }

  try {
    if (!Buffer.isBuffer(req.body)) throw new AppHttpError(400, "Send the photo as the body, with an image Content-Type", "INVALID_PHOTO");
    sendSuccess(res, req, 200, await createMeServiceFromRequest(req).setPhoto(userId, req.body));
  } catch (error) {
    next(error);
  }
});

meRouter.delete("/photo", async (req, res, next) => {
  const userId = req.user?.sub;
  if (!userId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }

  try {
    sendSuccess(res, req, 200, await createMeServiceFromRequest(req).removePhoto(userId));
  } catch (error) {
    next(error);
  }
});
