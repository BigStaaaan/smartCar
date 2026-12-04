const express = require('express');
const Joi = require('joi');
const authenticate = require('../../middlewares/auth.middleware');
const validate = require('../../middlewares/validate.middleware');
const asyncHandler = require('../../utils/async-handler');
const controller = require('./notifications.controller');

const router = express.Router();
router.use(authenticate);
router.get('/', asyncHandler(controller.list));
router.post('/device-tokens', validate(Joi.object({
  token: Joi.string().trim().min(1).max(512).required(),
  platform: Joi.string().valid('android', 'ios', 'web').optional(),
})), asyncHandler(controller.registerToken));
router.delete('/device-tokens', validate(Joi.object({
  token: Joi.string().trim().min(1).max(512).required(),
})), asyncHandler(controller.unregisterToken));
router.patch('/:id/read', asyncHandler(controller.markRead));
module.exports = router;
