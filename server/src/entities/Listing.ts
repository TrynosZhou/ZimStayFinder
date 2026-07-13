import {
  Entity,
  PrimaryColumn,
  Column,
  CreateDateColumn,
  ManyToOne,
  JoinColumn,
} from 'typeorm';
import { User } from './User';

@Entity('listings')
export class Listing {
  @PrimaryColumn('uuid')
  id!: string;

  @Column('uuid')
  ownerId!: string;

  @ManyToOne(() => User, { onDelete: 'CASCADE' })
  @JoinColumn({ name: 'ownerId' })
  owner?: User;

  @Column({ default: '' })
  ownerName!: string;

  @Column()
  title!: string;

  @Column({ type: 'text', default: '' })
  description!: string;

  @Column({ type: 'decimal', precision: 12, scale: 2 })
  price!: number;

  @Column({ default: 'USD' })
  currency!: string;

  @Column({ default: 'Zimbabwe' })
  country!: string;

  @Column({ default: 'Harare' })
  town!: string;

  @Column({ default: '' })
  streetAddress!: string;

  @Column({ type: 'jsonb', default: [] })
  amenities!: string[];

  @Column({ type: 'jsonb', default: [] })
  imageUrls!: string[];

  @Column({ default: '' })
  panoramaUrl!: string;

  @Column({ default: 'rent' })
  listingPurpose!: string;

  @Column({ default: true })
  isAvailable!: boolean;

  @Column({ default: '' })
  contactPhone!: string;

  @Column({ type: 'double precision', default: -17.8252 })
  latitude!: number;

  @Column({ type: 'double precision', default: 31.0335 })
  longitude!: number;

  /** active | paused | archived */
  @Column({ default: 'active' })
  status!: string;

  /** Paid featured placement (Phase 1). */
  @Column({ default: false })
  isFeatured!: boolean;

  @Column({ type: 'timestamptz', nullable: true })
  featuredUntil!: Date | null;

  @Column({ type: 'varchar', length: 64, nullable: true })
  featuredPaymentId!: string | null;

  @CreateDateColumn()
  timestamp!: Date;
}
