import {
  Entity,
  PrimaryColumn,
  Column,
  CreateDateColumn,
} from 'typeorm';

@Entity('users')
export class User {
  @PrimaryColumn('uuid')
  id!: string;

  @Column()
  name!: string;

  @Column({ unique: true })
  email!: string;

  @Column({ default: 'tenant' })
  role!: string;

  @Column({ default: '' })
  phone!: string;

  @Column({ default: 'Harare, Zimbabwe' })
  location!: string;

  @Column({ default: '' })
  token!: string;

  @Column({ default: '' })
  passwordHash!: string;

  /** Stripe Connect connected account id (acct_…) for deal payouts. */
  @Column({ type: 'varchar', length: 255, nullable: true })
  stripeConnectAccountId!: string | null;

  @Column({ default: false })
  stripeConnectChargesEnabled!: boolean;

  @Column({ default: false })
  stripeConnectPayoutsEnabled!: boolean;

  @Column({ default: false })
  stripeConnectDetailsSubmitted!: boolean;

  @CreateDateColumn()
  createdAt!: Date;
}
