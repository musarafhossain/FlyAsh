import { RawMaterialSchema } from '#database/schema'
import { compose } from '@adonisjs/core/helpers'
import { withUuid } from '#models/mixins/with_uuid'

export default class RawMaterial extends compose(RawMaterialSchema, withUuid) {}
